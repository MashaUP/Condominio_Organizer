class EventsController < ApplicationController
  load_and_authorize_resource :condominio
  load_and_authorize_resource through: :condominio

  def index
    @futuri = @condominio.events.futuri
    @passati = @condominio.events.passati.limit(50)
  end

  def show
  end

  def new
    @event.start_time = (Date.iso8601(params[:giorno].to_s) rescue 1.week.from_now.to_date).in_time_zone.change(hour: 18)
  end

  def create
    @event.user = current_user
    return render :new, status: :unprocessable_content unless @event.save
    redirect_to condominio_event_path(@condominio, @event), notice: "Evento creato.", alert: avvisa_tutti
  end

  def edit
  end

  def update
    return render :edit, status: :unprocessable_content unless @event.update(event_params)
    redirect_to condominio_event_path(@condominio, @event), notice: "Evento modificato.", alert: avvisa_tutti
  end

  def destroy
    problema = con_google("L'evento è rimasto su Google Calendar") { Calendario.new(@event).cancella if @event.calendar_id && Calendario.disponibile?(@event) }
    @event.destroy!
    redirect_to condominio_events_path(@condominio), notice: "Evento eliminato.", alert: problema
  end

  private
    def event_params = params.expect(event: %i[categoria titolo start_time])

    # Chi ha creato l'evento ha Google: gli inviti li manda Google Calendar. Altrimenti parte un'email con l'evento allegato.
    # Restituisce che cosa non ha funzionato, se c'è qualcosa da dire.
    def avvisa_tutti
      return con_google("L'evento non è su Google Calendar") { Calendario.new(@event).scrivi } if Calendario.disponibile?(@event)

      indirizzi = @condominio.users.where.not(id: current_user.id).pluck(:email)
      return if indirizzi.empty?
      return "Nessuno è stato avvisato: l'invio di email è spento." unless Posta.pronta?
      Posta.invia(CondominioMailer.evento(@event, current_user, indirizzi))
      nil
    rescue Posta::Errore => errore
      errore.message
    end
end
