class CondominiosController < ApplicationController
  include Bacheca

  QUANTI = 200
  load_and_authorize_resource except: %i[index create]

  def index
    authorize! :read, Condominio
    if current_user.is_admin?
      @condominios = Condominio.per_nome
      @condominios = @condominios.where("nome LIKE :testo OR comune LIKE :testo", testo: "%#{Condominio.sanitize_sql_like(params[:nome].squish)}%") if params[:nome].present?
      @condominios = @condominios.limit(QUANTI)
      @iscritti = Condomino.group(:condominio_id).count
      render :elenco
    else
      @condominos = current_user.condominos.includes(:condominio).sort_by { |c| [ c.is_condo_admin? ? 0 : 1, c.condominio.nome.downcase ] }
      @iscritti = Condomino.where(condominio_id: @condominos.map(&:condominio_id)).group(:condominio_id).count
    end
  end

  def show
    prepara_bacheca
  end

  def new
  end

  def create
    authorize! :create, Condominio
    @condominio = Condominio.apri(condominio_params, current_user)
    if @condominio.persisted?
      redirect_to condominio_path(@condominio), notice: "Condominio creato. Invita i condomini con il codice o per email."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
  end

  def update
    if @condominio.update(condominio_params)
      redirect_to condominio_path(@condominio), notice: "Modifiche salvate."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    problema = con_google("La cartella Drive è rimasta") { Cartelle.new(@condominio).cestina if @condominio.cartella? }
    @condominio.destroy!
    redirect_to root_path, notice: "#{@condominio.nome} è stato eliminato.", alert: problema
  end

  def codice
    @condominio.cambia_codice!
    redirect_to condominio_path(@condominio), notice: "Nuovo codice: quello di prima non vale più."
  end

  # Crea la cartella Drive oppure, se c'è già, le parti che mancano: per esempio di chi è entrato mentre Google non rispondeva.
  def cartella
    c_era = @condominio.cartella?
    return redirect_to condominio_path(@condominio), alert: "Prima collega Google dalla pagina Account." unless c_era || current_user.google?

    problema = con_google("Le cartelle Drive non sono complete") { c_era ? Cartelle.new(@condominio).completa : Cartelle.new(@condominio).crea(current_user) }
    redirect_to condominio_path(@condominio), **(problema ? { alert: problema } : { notice: c_era ? "Le cartelle ci sono tutte." : "Cartella creata nel tuo Drive e condivisa con i condomini." })
  end

  private
    def condominio_params = params.expect(condominio: %i[nome comune indirizzo avatar togli_foto])
end
