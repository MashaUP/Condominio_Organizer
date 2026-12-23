# Il modulo «Scrivici», aperto anche a chi non è iscritto.
class Contact
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :name, :string
  attribute :email, :string
  attribute :message, :string
  # Trappola per i programmi che compilano tutto: le persone non vedono questo campo.
  attribute :nickname, :string

  validates :name, presence: true, length: { maximum: 80 }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }, length: { maximum: 254 }
  validates :message, presence: true, length: { maximum: 5000 }

  def trappola? = nickname.present?
end
