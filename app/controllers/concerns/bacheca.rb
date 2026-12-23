# Quello che serve alla pagina del condominio. La mostrano CondominiosController e, quando un avviso ha un errore, PostsController.
module Bacheca
  QUANTI = 30

  private
    def prepara_bacheca
      @mese = (Date.iso8601("#{params[:mese]}-01") rescue Date.current.beginning_of_month)
      @eventi = @condominio.events.del_mese(@mese).group_by { |evento| evento.start_time.to_date }
      @prossimi = @condominio.events.futuri.limit(3)

      # `prima` è l'ultimo avviso della pagina precedente.
      @posts = @condominio.posts.includes(:comments, user: { avatar_attachment: :blob }).order(id: :desc).limit(QUANTI + 1)
      @posts = @posts.where(id: ...params[:prima].to_i) if params[:prima].present?
      @posts = @posts.to_a
      @altri_avvisi = @posts.pop.present? if @posts.size > QUANTI
      @post ||= Post.new(condominio: @condominio)

      @condominos = @condominio.condominos.includes(user: { avatar_attachment: :blob }).per_nome.to_a
      @io = @condominos.find { |condomino| condomino.user_id == current_user.id }
    end
end
