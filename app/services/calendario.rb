# Gli eventi del condominio su Google Calendar, nel calendario di chi li ha creati, con i condomini tra gli invitati.
class Calendario
  EVENTI = "#{GoogleApi::BASE}/calendar/v3/calendars/primary/events".freeze

  def initialize(evento)
    @evento = evento
  end

  def self.disponibile?(evento) = evento.user&.google? || false

  # Crea l'evento o aggiorna quello che c'è già. Se è stato cancellato da Google, lo ricrea.
  def scrivi
    risposta = aggiorna || api.post(EVENTI, parametri: { sendUpdates: "all" }, json: corpo)
    @evento.update_columns(calendar_id: risposta["id"])
  end

  def cancella
    api.delete("#{EVENTI}/#{@evento.calendar_id}", parametri: { sendUpdates: "all" }) if @evento.calendar_id
  rescue GoogleApi::Errore => errore
    raise unless [ 404, 410 ].include?(errore.stato)
  end

  private
    def api = @api ||= GoogleApi.new(@evento.user)

    def aggiorna
      api.patch("#{EVENTI}/#{@evento.calendar_id}", parametri: { sendUpdates: "all" }, json: corpo) if @evento.calendar_id
    rescue GoogleApi::Errore => errore
      raise unless [ 404, 410 ].include?(errore.stato)
    end

    def corpo
      invitati = @evento.condominio.users.where.not(id: @evento.user_id).pluck(:email)
      {
        summary: @evento.oggetto, location: @evento.luogo,
        start: { dateTime: @evento.start_time.iso8601, timeZone: "Europe/Rome" },
        end: { dateTime: @evento.fine.iso8601, timeZone: "Europe/Rome" },
        attendees: invitati.map { |email| { email: } },
        guestsCanSeeOtherGuests: false,
        reminders: { useDefault: false, overrides: [ { method: "email", minutes: @evento.preavviso.in_minutes.to_i } ] }
      }
    end
end
