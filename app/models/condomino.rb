# L'iscrizione di un utente a un condominio, con o senza il ruolo di amministratore.
class Condomino < ApplicationRecord
  belongs_to :condominio
  belongs_to :user

  validates :user_id, uniqueness: { scope: :condominio_id, message: "è già iscritto a questo condominio" }

  scope :per_nome, -> { joins(:user).order(Arel.sql("lower(users.uname)")) }

  after_create -> { condominio.requests.where(user:).destroy_all }
  after_destroy :passa_il_ruolo, unless: -> { destroyed_by_association&.foreign_key.to_s == "condominio_id" }

  private
    # Un condominio non resta mai senza amministratore: il ruolo passa a chi è iscritto da più tempo.
    # Se non resta nessuno, il condominio non serve più.
    def passa_il_ruolo
      rimasti = Condomino.where(condominio_id:).order(:created_at, :id)
      return condominio.destroy! if rimasti.none?
      rimasti.first.update!(is_condo_admin: true) if rimasti.none?(&:is_condo_admin?)
    end
end
