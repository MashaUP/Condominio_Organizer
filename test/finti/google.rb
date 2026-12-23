require "json"
require "puma"
require "puma/server"
require "socket"

# Google finto: token, Gmail, Calendar e Drive, in memoria. Le forme delle risposte vengono dalla documentazione ufficiale
# (dicembre 2026), non da risposte viste dal vivo.
class GoogleFinto
  Chiamata = Struct.new(:metodo, :percorso, :parametri, :corpo, :token)
  attr_reader :porta, :chiamate, :file, :permessi, :eventi, :email, :pagine
  attr_accessor :revocato

  def initialize
    @porta = TCPServer.open("127.0.0.1", 0) { |s| s.addr[1] }
    azzera
  end

  def base = "http://127.0.0.1:#{porta}"

  def avvia
    @server = Puma::Server.new(method(:rispondi), nil, min_threads: 1, max_threads: 4, log_writer: Puma::LogWriter.null)
    @server.add_tcp_listener("127.0.0.1", porta)
    @server.run
  end

  def azzera
    @chiamate, @file, @permessi, @eventi, @email, @guasti = [], {}, Hash.new { |h, k| h[k] = {} }, {}, [], []
    @pagine = {} # percorso => testo: serve a fingere GitHub
    @revocato = false
    @contatore = 0
  end

  # Il prossimo `percorso` che contiene questo testo risponde con `stato`.
  def guasta(percorso, stato, motivo = nil) = @guasti << [ percorso, stato, motivo ]

  def rispondi(env)
    percorso = env["PATH_INFO"]
    corpo = env["rack.input"].read.to_s
    parametri = Rack::Utils.parse_query(env["QUERY_STRING"])
    token = env["HTTP_AUTHORIZATION"].to_s.delete_prefix("Bearer ")
    @chiamate << Chiamata.new(env["REQUEST_METHOD"], percorso, parametri, corpo, token)

    if (quale = @guasti.index { |testo, _| percorso.include?(testo) })
      guasto = @guasti.delete_at(quale)
      return json(guasto[1], { error: { code: guasto[1], errors: [ { reason: guasto[2] } ] } })
    end
    return [ @pagine.key?(percorso) ? 200 : 404, {}, [ @pagine[percorso].to_s ] ] if percorso.start_with?("/github/")
    return rinnova(Rack::Utils.parse_query(corpo)) if percorso == "/token"
    return json(401, { error: { code: 401, errors: [ { reason: "authError" } ] } }) unless token.start_with?("buono")

    dati = JSON.parse(corpo) if env["CONTENT_TYPE"].to_s.start_with?("application/json") && !corpo.empty?
    smista(env["REQUEST_METHOD"], percorso, dati, corpo)
  end

  private
    def json(stato, dati) = [ stato, { "content-type" => "application/json" }, [ dati ? dati.to_json : "" ] ]
    def nuovo(prefisso) = "#{prefisso}-#{@contatore += 1}"

    def rinnova(modulo)
      return json(400, { error: "invalid_grant" }) if @revocato || modulo["refresh_token"].to_s.empty?
      json(200, { access_token: nuovo("buono-rinnovato"), expires_in: 3599, token_type: "Bearer" })
    end

    def smista(metodo, percorso, dati, corpo)
      case [ metodo, percorso ]
      in [ "POST", "/gmail/v1/users/me/messages/send" ]
        @email << Mail.new(Base64.urlsafe_decode64(dati.fetch("raw")))
        json(200, { id: nuovo("email") })
      in [ "POST", "/calendar/v3/calendars/primary/events" ]
        id = nuovo("evento")
        json(200, @eventi[id] = dati.merge("id" => id))
      in [ "PATCH" | "DELETE", %r{\A/calendar/v3/calendars/primary/events/(.+)\z} ]
        id = $1
        return json(404, { error: { code: 404, errors: [ { reason: "notFound" } ] } }) unless @eventi.key?(id)
        return json(204, nil).tap { @eventi.delete(id) } if metodo == "DELETE"
        json(200, @eventi[id].merge!(dati))
      in [ "POST", "/drive/v3/files" ]
        crea_file(dati)
      in [ "POST", "/upload/drive/v3/files" ]
        pezzi = corpo.split(/--\h{32}(?:--)?\r\n/).reject(&:empty?)
        crea_file(JSON.parse(pezzi[0].split("\r\n\r\n", 2)[1]).merge("contenuto" => pezzi[1].split("\r\n\r\n", 2)[1].delete_suffix("\r\n")))
      in [ "PATCH", %r{\A/drive/v3/files/([^/]+)\z} ]
        json(200, @file.fetch($1).merge!(dati))
      in [ "POST", %r{\A/drive/v3/files/([^/]+)/permissions\z} ]
        cartella, id = $1, "permesso-#{dati["emailAddress"]}" # legato alla persona, uguale per tutte le cartelle
        @permessi[cartella][id] = dati["emailAddress"]
        json(200, { id: })
      in [ "DELETE", %r{\A/drive/v3/files/([^/]+)/permissions/([^/]+)\z} ]
        @permessi[$1].delete($2) ? json(204, nil) : json(404, { error: { code: 404 } })
      else
        json(404, { error: { code: 404, message: "rotta finta sconosciuta: #{metodo} #{percorso}" } })
      end
    end

    def crea_file(dati)
      id = nuovo("file")
      @file[id] = dati.merge("id" => id)
      json(200, { id: })
    end
end
