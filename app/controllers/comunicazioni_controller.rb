# Scrivere ai condomini oppure, con `a=staff`, a chi gestisce il sito.
class ComunicazioniController < ApplicationController
  load_resource :condominio
  before_action -> { authorize! :scrivi, @condominio }
  before_action :prepara
  rate_limit to: 10, within: 1.hour, only: :create, with: -> { redirect_to root_path, alert: "Hai mandato molti messaggi: riprova tra un'ora." }

  def new
    @comunicazione = Comunicazione.new(destinatari: @condominos.map(&:id))
  end

  def create
    @comunicazione = Comunicazione.new(testo: params.dig(:comunicazione, :testo), destinatari: @allo_staff ? [ :staff ] : scelti.map(&:id))
    return render :new, status: :unprocessable_content unless @comunicazione.valid?

    if @allo_staff
      Posta.invia(CondominioMailer.allo_staff(@condominio, current_user, @comunicazione.testo), da: current_user)
      redirect_to condominio_path(@condominio), notice: "Messaggio mandato allo staff del sito."
    else
      Posta.invia(CondominioMailer.ai_condomini(@condominio, current_user, @comunicazione.testo, scelti.map { |c| c.user.email }), da: current_user)
      redirect_to condominio_path(@condominio), notice: "Messaggio mandato a #{helpers.conta(scelti.size, "persona", "persone")}."
    end
  rescue Posta::Errore => errore
    flash.now[:alert] = errore.message
    render :new, status: :unprocessable_content
  end

  private
    def prepara
      @allo_staff = params[:a] == "staff"
      @condominos = @condominio.condominos.where.not(user_id: current_user.id).includes(:user).per_nome
    end

    # Solo persone di questo condominio, qualunque cosa arrivi dal modulo.
    def scelti = @scelti ||= @condominos.where(id: Array(params.dig(:comunicazione, :destinatari))).to_a
end
