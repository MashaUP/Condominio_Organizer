class PostsController < ApplicationController
  include Bacheca

  PESO_MASSIMO = 20.megabytes
  load_and_authorize_resource :condominio, only: :create
  load_and_authorize_resource :post, through: :condominio, only: :create
  load_and_authorize_resource :post, except: :create

  def show
    @comments = @post.comments.includes(user: { avatar_attachment: :blob }).order(:id)
    @comment = Comment.new
  end

  def create
    @post.user = current_user
    file = params.dig(:post, :file)
    @post.validate
    @post.errors.add(:base, "Il file può pesare al massimo 20 MB") if file.respond_to?(:size) && file.size > PESO_MASSIMO
    if @post.errors.any?
      prepara_bacheca
      return render "condominios/show", status: :unprocessable_content
    end

    @post.save!
    avviso, problema = archivia(file)
    redirect_to condominio_path(@condominio), notice: [ "Pubblicato in bacheca.", avviso ].compact.join(" "), alert: problema
  end

  def destroy
    @post.destroy!
    redirect_to condominio_path(@post.condominio), notice: "Avviso eliminato."
  end

  private
    def post_params = params.expect(post: %i[title body])

    # Il file di un condomino va nella sua cartella; quello di un amministratore in quelle delle persone che sceglie.
    def archivia(file)
      return unless file.respond_to?(:original_filename)
      return [ nil, "Il file non è stato caricato: la cartella Drive non è attiva." ] unless @condominio.cartella?

      io = @condominio.condominos.find_by(user: current_user)
      destinatari = io&.is_condo_admin? ? @condominio.condominos.where(id: params.dig(:post, :condomino_ids)) : [ io ].compact
      return [ nil, "Il file non è stato caricato: scegli a chi mandarlo." ] if destinatari.none?

      cartelle = Cartelle.new(@condominio)
      problema = con_google("Il file non è stato caricato") { destinatari.each { |condomino| cartelle.carica(file, condomino) } }
      [ (problema ? nil : "Il file è nella cartella Drive."), problema ]
    end
end
