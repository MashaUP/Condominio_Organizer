# La richiesta di entrare in un condominio, che un amministratore accetta o rifiuta.
class Request < ApplicationRecord
  belongs_to :condominio
  belongs_to :user

  validates :user_id, uniqueness: { scope: :condominio_id, message: "ha già una richiesta in attesa" }
  validate :non_ancora_iscritto, on: :create

  # Creando l'iscrizione la richiesta si chiude da sola.
  def accetta! = condominio.condominos.create!(user:)

  private
    def non_ancora_iscritto
      errors.add(:base, "Sei già iscritto a questo condominio") if Condomino.exists?(condominio_id:, user_id:)
    end
end
