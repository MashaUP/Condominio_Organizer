class RequestsController < ApplicationController
  load_and_authorize_resource except: %i[index create]

  def index
    authorize! :read, Request
    @inviate = current_user.requests.includes(:condominio).order(:created_at)
    @ricevute = Request.accessible_by(current_ability, :accetta).where.not(user_id: current_user.id).includes(:condominio, user: { avatar_attachment: :blob }).order(:created_at)
  end

  def create
    @request = current_user.requests.build(condominio: Condominio.find(params[:condominio_id]))
    authorize! :create, @request
    if @request.save
      redirect_to requests_path, notice: "Richiesta mandata: entrerai quando un amministratore la accetta."
    else
      redirect_to enter_path, alert: @request.errors.full_messages.to_sentence
    end
  end

  def accetta
    condominio = @request.condominio
    condomino = @request.accetta!
    problema = con_google("La cartella Drive non è stata creata") { Cartelle.new(condominio).accogli(condomino) if condominio.cartella? }
    redirect_to requests_path, notice: "#{condomino.user.uname} è entrato in #{condominio.nome}.", alert: problema
  end

  def destroy
    @request.destroy!
    redirect_to requests_path, notice: @request.user_id == current_user.id ? "Richiesta annullata." : "Richiesta rifiutata."
  end
end
