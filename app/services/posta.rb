# Manda un'email e dice se è partita: dall'account Gmail di chi scrive, se l'ha collegato, altrimenti dalla casella del sito.
class Posta
  class Errore < StandardError; end

  # Si può scrivere a nome di questa persona?
  def self.pronta?(utente = nil) = Rails.configuration.x.posta.attiva || utente&.google? || false

  # `email` è un messaggio di CondominioMailer. I destinatari sono in copia nascosta: nessuno vede gli altri indirizzi.
  def self.invia(email, da: nil)
    if da&.google?
      email.message.from = ActionMailer::Base.email_address_with_name(da.email, da.uname)
      # La copia nascosta va scritta nel messaggio: Gmail la legge, consegna e la toglie.
      email.message[:bcc]&.include_in_headers = true
      GoogleApi.new(da).post("#{GoogleApi::GMAIL}/gmail/v1/users/me/messages/send", json: { raw: Base64.urlsafe_encode64(email.message.encoded) })
    elsif pronta?
      email.deliver_now
    else
      raise Errore, "L'invio di email è spento: chi gestisce il sito non ha configurato la posta."
    end
    true
  rescue GoogleApi::Errore => errore
    raise Errore, "Email non inviata: Google #{errore.message}."
  rescue Net::SMTPError, *GoogleApi::RETE => errore
    Rails.logger.error("Posta: #{errore.class}")
    raise Errore, "Email non inviata: la casella del sito non risponde. Riprova tra poco."
  end
end
