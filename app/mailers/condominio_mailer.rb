# Tutte le email del sito. Chi risponde scrive a chi ha mandato il messaggio, non alla casella di servizio.
# I destinatari sono sempre in copia nascosta.
class CondominioMailer < ApplicationMailer
  def contatto(contact)
    @contact = contact
    mail to: casella, reply_to: email_address_with_name(contact.email, contact.name), subject: "Messaggio dal sito"
  end

  def invito(condominio, mittente, email)
    @condominio, @mittente = condominio, mittente
    mail to: email, reply_to: mittente.email, subject: "Invito: #{condominio.nome}"
  end

  def ai_condomini(condominio, mittente, testo, indirizzi)
    @condominio, @mittente, @testo = condominio, mittente, testo
    mail bcc: indirizzi, reply_to: mittente.email, subject: "#{condominio.nome}: messaggio dell'amministratore"
  end

  def allo_staff(condominio, mittente, testo)
    @condominio, @mittente, @testo = condominio, mittente, testo
    mail to: casella, reply_to: mittente.email, subject: "Messaggio dall'amministratore di #{condominio.nome}"
  end

  def agli_amministratori(mittente, testo, indirizzi)
    @mittente, @testo = mittente, testo
    mail bcc: indirizzi, reply_to: mittente.email, subject: "Messaggio dallo staff di CondominioOrganizer"
  end

  def evento(evento, mittente, indirizzi)
    @evento, @mittente = evento, mittente
    attachments["evento.ics"] = { mime_type: "text/calendar", content: calendario(evento) }
    mail bcc: indirizzi, reply_to: mittente.email, subject: "#{evento.oggetto} – #{l(evento.start_time, format: :giorno)}"
  end

  private
    def casella = Rails.configuration.x.posta.casella || Rails.configuration.x.posta.mittente

    # Lo stesso `uid` a ogni modifica: nel calendario di chi lo riceve l'evento si aggiorna invece di raddoppiare.
    def calendario(evento)
      Icalendar::Calendar.new.tap do |calendario|
        calendario.publish
        calendario.event do |voce|
          voce.uid = "evento-#{evento.id}@#{Rails.configuration.x.indirizzo.host}"
          voce.sequence = evento.updated_at.to_i - evento.created_at.to_i
          voce.dtstart = Icalendar::Values::DateTime.new(evento.start_time.utc, "tzid" => "UTC")
          voce.dtend = Icalendar::Values::DateTime.new(evento.fine.utc, "tzid" => "UTC")
          voce.summary = evento.oggetto
          voce.location = evento.luogo
          voce.alarm do |avviso|
            avviso.action = "DISPLAY"
            avviso.summary = evento.oggetto
            avviso.trigger = "-P#{evento.preavviso.in_days.to_i}D"
          end
        end
      end.to_ical
    end
end
