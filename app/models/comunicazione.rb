# Un messaggio scritto a mano: dell'amministratore ai condomini o allo staff, dello staff agli amministratori.
class Comunicazione
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :testo, :string
  attribute :destinatari, default: -> { [] }

  validates :testo, presence: true, length: { maximum: 5000 }
  validates :destinatari, presence: { message: "mancano: scegli almeno una persona" }
end
