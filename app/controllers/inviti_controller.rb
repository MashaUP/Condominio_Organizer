# Manda per email il codice del condominio.
class InvitiController < ApplicationController
  load_resource :condominio
  before_action -> { authorize! :update, @condominio }
  rate_limit to: 20, within: 1.hour, only: :create, with: -> { redirect_to root_path, alert: "Hai mandato molti inviti: riprova tra un'ora." }

  def new
  end

  def create
    @email = params[:email].to_s.strip
    unless @email.match?(URI::MailTo::EMAIL_REGEXP)
      flash.now[:alert] = "Scrivi un indirizzo email valido."
      return render :new, status: :unprocessable_content
    end
    Posta.invia(CondominioMailer.invito(@condominio, current_user, @email), da: current_user)
    redirect_to condominio_condominos_path(@condominio), notice: "Invito mandato a #{@email}."
  rescue Posta::Errore => errore
    flash.now[:alert] = errore.message
    render :new, status: :unprocessable_content
  end
end
