# Il pannello dello staff del sito.
class AdminController < ApplicationController
  QUANTI = 200
  before_action -> { authorize! :gestisci, :sito }

  def index
    @utenti = User.with_attached_avatar.per_nome
    @utenti = @utenti.where("uname LIKE :testo OR email LIKE :testo", testo: "%#{User.sanitize_sql_like(params[:nome].squish)}%") if params[:nome].present?
    @utenti = @utenti.limit(QUANTI)
    @numeri = {
      "Utenti" => User.count, "Staff" => User.where(is_admin: true).count,
      "Amministratori di condominio" => Condomino.where(is_condo_admin: true).distinct.count(:user_id),
      "Condomini" => Condominio.count, "Richieste in attesa" => Request.count,
      "Post" => Post.count, "Commenti" => Comment.count, "Eventi" => Event.count
    }
  end
end
