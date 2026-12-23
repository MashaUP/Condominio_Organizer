require "json"
require "net/http"

# Versione, link e «Cerca aggiornamento». Le fonti sono version.json e links.json, nella radice del repository.
module Progetto
  RADICE = Pathname(__dir__).join("..")
  VERSIONE = JSON.parse(RADICE.join("version.json").read).fetch("version")
  OSPITI = { "github" => %w[github.com], "discord" => %w[discord.gg discord.com], "kofi" => %w[ko-fi.com] }.freeze
  DODICI_ORE = 12 * 60 * 60
  Link = Struct.new(:url, :label, :attivo)
  Esito = Struct.new(:stato, :versione, :note, :messaggio, keyword_init: true)

  class << self
    # Ogni voce si controlla da sola: una sbagliata resta al valore di riserva, le altre passano.
    def link_validi(dati, riserva = {})
      voci = dati.is_a?(Hash) && dati["links"].is_a?(Hash) ? dati["links"] : {}
      OSPITI.each_with_object(riserva.dup) do |(chiave, ospiti), buoni|
        voce = voci[chiave]
        next unless voce.is_a?(Hash)
        indirizzo = URI(voce["url"].to_s) rescue next
        next unless indirizzo.scheme == "https" && ospiti.include?(indirizzo.host)
        etichetta = (voce["label"] || buoni[chiave]&.label || chiave).to_s.first(40)
        buoni[chiave] = Link.new(indirizzo.to_s, etichetta, voce["enabled"] != false)
      end
    end

    # I link si rileggono al massimo ogni 12 ore, senza far aspettare la pagina.
    def link
      if !Rails.env.test? && Time.now.to_i - @letti.to_i > DODICI_ORE
        @letti = Time.now.to_i
        Thread.new { rileggi_link }
      end
      @link ||= di_serie
    end

    # Un controllo al minuto: premendo di nuovo prima, si rivede l'ultimo esito.
    def cerca_aggiornamento
      return @esito if @esito && Time.now - @controllato < 60
      @controllato = Time.now
      rileggi_link
      nuova = scarica("version.json")
      raise "versione illeggibile" unless nuova["version"].to_s.match?(/\A\d+\.\d+\.\d+\z/)
      piu_recente = Gem::Version.new(nuova["version"]) > Gem::Version.new(VERSIONE)
      note = Array(nuova["notes"]).first(12).map { |n| n.to_s.first(300) }
      @esito = Esito.new(stato: piu_recente ? :nuova : :attuale, versione: nuova["version"], note:)
    rescue StandardError => errore
      @esito = Esito.new(stato: :errore, messaggio: spiega(errore))
    end

    # Solo per le prove.
    def azzera = @link = @letti = @esito = @controllato = nil

    private
      def di_serie = @di_serie ||= link_validi(JSON.parse(RADICE.join("links.json").read))

      def rileggi_link
        @letti = Time.now.to_i
        @link = link_validi(scarica("links.json"), di_serie)
      rescue StandardError
        @link ||= di_serie # senza rete valgono i link già noti
      end

      def scarica(nome)
        indirizzo = URI("#{ENV.fetch("UPDATE_URL", "https://raw.githubusercontent.com")}#{URI(di_serie.fetch("github").url).path}/main/#{nome}")
        risposta = Net::HTTP.start(indirizzo.host, indirizzo.port, use_ssl: indirizzo.scheme == "https", open_timeout: 5, read_timeout: 5) do |http|
          http.get(indirizzo.request_uri)
        end
        raise RispostaSbagliata, risposta.code unless risposta.is_a?(Net::HTTPSuccess)
        JSON.parse(risposta.body)
      end

      def spiega(errore)
        return "GitHub non è raggiungibile da qui." unless errore.is_a?(RispostaSbagliata)
        case errore.message
        when "404" then "version.json non si trova: il repository è privato oppure ha un altro nome (si cambia in links.json)."
        when "403", "429" then "GitHub chiede di aspettare: riprova tra qualche minuto."
        else "GitHub ha risposto con un errore (#{errore.message})."
        end
      end
  end

  class RispostaSbagliata < StandardError; end
end
