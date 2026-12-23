# Le cartelle Drive di un condominio. Stanno nel Drive dell'amministratore che le ha create: gli account di servizio
# di Google non possono più conservare file. Ogni condomino ha una sottocartella che vedono solo lui e gli amministratori.
#
# Un'iscrizione ha `folder_id`, la sottocartella, e `permission_id`, che si scrive solo quando Google ha dato il permesso:
# se manca, quella persona non vede ancora la sua parte. Per Google l'identificativo è lo stesso su tutte le cartelle.
class Cartelle
  FILE = "#{GoogleApi::BASE}/drive/v3/files".freeze
  CARICA = "#{GoogleApi::BASE}/upload/drive/v3/files".freeze
  CARTELLA = "application/vnd.google-apps.folder".freeze

  def self.indirizzo(id) = "https://drive.google.com/drive/folders/#{id}"

  def initialize(condominio)
    @condominio = condominio
  end

  def crea(proprietario)
    @condominio.folder_owner = proprietario
    radice = nuova_cartella("CondominioOrganizer - #{@condominio.nome}")
    @condominio.transaction do
      @condominio.update!(folder_id: radice)
      @condominio.condominos.update_all(folder_id: nil, permission_id: nil)
    end
    completa
  end

  # Dà a ciascuno la sua parte. Si può ripetere: chi l'ha già resta com'è.
  def completa = @condominio.senza_cartella.includes(:user).find_each { |condomino| accogli(condomino) }

  # Un amministratore vede la cartella intera, un condomino solo la sua. Chi possiede la cartella vede già tutto.
  def accogli(condomino)
    return if condomino.user_id == @condominio.folder_owner_id
    cartella = condomino.is_condo_admin? ? @condominio.folder_id : sottocartella(condomino)
    condomino.update_columns(permission_id: condividi(cartella, condomino.user))
  end

  # Il ruolo è cambiato. Chi non è più amministratore perde prima la cartella intera, poi riprende la sua.
  def aggiorna(condomino)
    chiudi(@condominio.folder_id, condomino) unless condomino.is_condo_admin?
    accogli(condomino)
  end

  # La persona esce: i documenti restano, ma non li vede più.
  def saluta(condomino)
    [ @condominio.folder_id, condomino.folder_id ].compact.each { |cartella| chiudi(cartella, condomino) }
  end

  def carica(file, condomino)
    accogli(condomino) unless condomino.permission_id
    dati = { name: file.original_filename, parents: [ sottocartella(condomino) ] }.to_json
    separatore = SecureRandom.hex(16)
    corpo = +"".b
    corpo << "--#{separatore}\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n#{dati}\r\n".b
    corpo << "--#{separatore}\r\nContent-Type: #{file.content_type}\r\n\r\n".b << file.read.b << "\r\n--#{separatore}--\r\n".b
    file.rewind
    api.post(CARICA, parametri: { uploadType: "multipart", fields: "id" }, corpo:, tipo: "multipart/related; boundary=#{separatore}")
  end

  # Nel cestino si recupera per 30 giorni.
  def cestina = api.patch("#{FILE}/#{@condominio.folder_id}", json: { trashed: true })

  private
    def api = @api ||= GoogleApi.new(@condominio.folder_owner)

    def nuova_cartella(nome, dentro: nil)
      api.post(FILE, parametri: { fields: "id" }, json: { name: nome, mimeType: CARTELLA, parents: dentro && [ dentro ] }.compact).fetch("id")
    end

    def sottocartella(condomino)
      condomino.folder_id || nuova_cartella(condomino.user.uname, dentro: @condominio.folder_id).tap { |id| condomino.update_columns(folder_id: id) }
    end

    # Chi non ha un account Google riceve per forza un'email con l'invito.
    def condividi(cartella, utente)
      avvisa = !utente.email.end_with?("@gmail.com")
      api.post("#{FILE}/#{cartella}/permissions", parametri: { sendNotificationEmail: avvisa, fields: "id" }, json: { type: "user", role: "writer", emailAddress: utente.email }).fetch("id")
    end

    def chiudi(cartella, condomino)
      api.delete("#{FILE}/#{cartella}/permissions/#{condomino.permission_id}") if condomino.permission_id
    rescue GoogleApi::Errore => errore
      raise unless errore.stato == 404 # il permesso non c'era
    end
end
