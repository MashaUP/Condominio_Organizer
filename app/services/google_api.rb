require "net/http"

# Una sola strada per parlare con Google: limite di tempo, permesso rinnovato da solo, errori leggibili.
class GoogleApi
  # Il messaggio completa la frase «Google …».
  class Errore < StandardError
    attr_reader :stato

    def initialize(messaggio, stato = nil)
      super(messaggio)
      @stato = stato
    end
  end

  TOKEN = ENV.fetch("GOOGLE_TOKEN_URL", "https://oauth2.googleapis.com/token")
  BASE = ENV.fetch("GOOGLE_API_URL", "https://www.googleapis.com")
  GMAIL = ENV.fetch("GMAIL_API_URL", "https://gmail.googleapis.com")
  LIMITE = 15
  RETE = [ SocketError, SystemCallError, Timeout::Error, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError ].freeze

  def self.attiva? = ENV["GOOGLE_API_ID"].present? && ENV["GOOGLE_API_SECRET"].present?

  def initialize(utente)
    @utente = utente
  end

  def get(url, **) = chiama(Net::HTTP::Get, url, **)
  def post(url, **) = chiama(Net::HTTP::Post, url, **)
  def patch(url, **) = chiama(Net::HTTP::Patch, url, **)
  def delete(url, **) = chiama(Net::HTTP::Delete, url, **)

  private
    def chiama(metodo, url, parametri: {}, json: nil, corpo: nil, tipo: nil, riprova: true)
      indirizzo = URI(url)
      indirizzo.query = parametri.to_query if parametri.any?
      richiesta = metodo.new(indirizzo)
      richiesta["Authorization"] = "Bearer #{token}"
      if json
        richiesta.body = json.to_json
        richiesta.content_type = "application/json"
      elsif corpo
        richiesta.body = corpo
        richiesta["Content-Type"] = tipo
      end
      esegui(richiesta, indirizzo)
    rescue Errore => errore
      raise unless errore.stato == 401 && riprova
      # Google ha annullato il token prima della scadenza: se ne chiede uno nuovo, una volta sola.
      @utente.google_scade_il = nil
      chiama(metodo, url, parametri:, json:, corpo:, tipo:, riprova: false)
    end

    # Il token vale un'ora: si rinnova un minuto prima che scada.
    def token
      return @utente.google_token if @utente.google_token.present? && @utente.google_scade_il&.after?(1.minute.from_now)
      raise Errore, "non ha più il permesso: ricollega l'account" if @utente.google_refresh_token.blank?

      richiesta = Net::HTTP::Post.new(URI(TOKEN))
      richiesta.set_form_data(client_id: ENV["GOOGLE_API_ID"], client_secret: ENV["GOOGLE_API_SECRET"], refresh_token: @utente.google_refresh_token, grant_type: "refresh_token")
      dati = esegui(richiesta, URI(TOKEN))
      @utente.update_columns(google_token: dati.fetch("access_token"), google_scade_il: dati.fetch("expires_in", 3600).to_i.seconds.from_now)
      @utente.google_token
    rescue Errore => errore
      raise unless errore.stato == 400
      # Il permesso è stato tolto dall'account Google.
      @utente.scollega_google
      raise Errore, "non ha più il permesso: ricollega l'account"
    end

    def esegui(richiesta, indirizzo)
      risposta = Net::HTTP.start(indirizzo.host, indirizzo.port, use_ssl: indirizzo.scheme == "https", open_timeout: 5, read_timeout: LIMITE, write_timeout: LIMITE) { |http| http.request(richiesta) }
      dati = JSON.parse(risposta.body.presence || "{}") rescue {}
      return dati if risposta.is_a?(Net::HTTPSuccess)

      motivo = dati.dig("error", "errors", 0, "reason") if dati["error"].is_a?(Hash)
      Rails.logger.warn("Google: #{richiesta.method} #{indirizzo.path} → #{risposta.code} #{motivo}")
      raise Errore.new(spiega(risposta.code.to_i, motivo), risposta.code.to_i)
    rescue *RETE
      raise Errore, "non risponde: riprova tra poco"
    end

    def spiega(stato, motivo)
      return "ha lo spazio esaurito" if motivo == "storageQuotaExceeded"
      case stato
      when 401 then "non accetta più il collegamento: ricollega l'account"
      when 403 then "non ha dato tutti i permessi: ricollega l'account e accetta ogni voce"
      when 404 then "non trova quello che cerchiamo: forse è stato cancellato da lì"
      when 429 then "chiede di aspettare: riprova tra qualche minuto"
      else "ha risposto con un errore (#{stato})"
      end
    end
end
