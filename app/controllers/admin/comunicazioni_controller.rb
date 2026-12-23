# Lo staff scrive agli amministratori dei condomini.
class Admin::ComunicazioniController < ApplicationController
  before_action -> { authorize! :gestisci, :sito }
  before_action -> { @amministratori = User.where(id: Condomino.where(is_condo_admin: true).select(:user_id)).where.not(id: current_user.id).per_nome }

  def new
    @comunicazione = Comunicazione.new
  end

  def create
    scelti = @amministratori.where(id: Array(params.dig(:comunicazione, :destinatari)))
    @comunicazione = Comunicazione.new(testo: params.dig(:comunicazione, :testo), destinatari: scelti.map(&:id))
    return render :new, status: :unprocessable_content unless @comunicazione.valid?

    Posta.invia(CondominioMailer.agli_amministratori(current_user, @comunicazione.testo, scelti.map(&:email)), da: current_user)
    redirect_to admin_path, notice: "Messaggio mandato a #{helpers.conta(scelti.size, "amministratore", "amministratori")}."
  rescue Posta::Errore => errore
    flash.now[:alert] = errore.message
    render :new, status: :unprocessable_content
  end
end
