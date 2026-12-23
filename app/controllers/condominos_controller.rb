# Le persone di un condominio e il loro ruolo.
class CondominosController < ApplicationController
  CARTELLA_RESTA = "La cartella Drive resta nell'account di chi l'ha creata: un altro amministratore può crearne una nuova."
  load_and_authorize_resource :condominio
  load_and_authorize_resource :condomino, through: :condominio

  def index
    @condominos = @condominos.includes(user: { avatar_attachment: :blob }).per_nome
    @amministratori, @altri = @condominos.partition(&:is_condo_admin?)
  end

  # Uscire dal condominio, oppure far uscire qualcuno.
  def destroy
    problema = con_google("Le cartelle Drive non sono state aggiornate") { Cartelle.new(@condominio).saluta(@condomino) if @condominio.cartella? }
    problema = CARTELLA_RESTA if sua_la_cartella?
    @condomino.destroy!
    if @condomino.user_id == current_user.id
      redirect_to root_path, notice: "Sei uscito da #{@condominio.nome}.", alert: problema
    else
      redirect_to condominio_condominos_path(@condominio), notice: "#{@condomino.user.uname} non fa più parte del condominio.", alert: problema
    end
  end

  def eleva
    @condomino.update!(is_condo_admin: true)
    redirect_to condominio_condominos_path(@condominio), notice: "#{@condomino.user.uname} è un amministratore.", alert: aggiorna_cartelle(@condomino)
  end

  # Chi è l'unico amministratore deve indicare chi prende il suo posto.
  def cedi
    erede = @condominio.condominos.where(is_condo_admin: false).find_by(id: params[:erede_id]) if params[:erede_id].present?
    if erede.nil? && @condominio.amministratori.where.not(id: @condomino.id).none?
      return redirect_to condominio_condominos_path(@condominio), alert: "Sei l'unico amministratore: scegli prima chi prende il tuo posto."
    end

    era_sua = sua_la_cartella?
    @condominio.transaction do
      erede&.update!(is_condo_admin: true)
      @condomino.update!(is_condo_admin: false)
    end
    problema = [ erede, @condomino ].compact.filter_map { |condomino| aggiorna_cartelle(condomino) }.first
    problema = CARTELLA_RESTA if era_sua
    redirect_to condominio_condominos_path(@condominio), notice: "Hai ceduto il ruolo di amministratore#{" a #{erede.user.uname}" if erede}.", alert: problema
  end

  private
    def sua_la_cartella? = @condominio.cartella? && @condominio.folder_owner_id == @condomino.user_id

    def aggiorna_cartelle(condomino)
      return unless @condominio.reload.cartella?
      con_google("Le cartelle Drive non sono state aggiornate") { Cartelle.new(@condominio).aggiorna(condomino) }
    end
end
