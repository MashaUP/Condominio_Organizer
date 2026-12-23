class Condominio < ApplicationRecord
  include ConImmagine

  # Senza lettere e numeri che si confondono (0 e o, 1 e l): il codice si detta anche a voce.
  ALFABETO = [ *"a".."z", *"2".."9" ].without("l", "o").freeze
  INDIRIZZO = /\A\p{L}[\p{L}\p{M}\d .'’\-]*\p{L}\.?,? \d+(?:[ \/]?[\p{L}\d]{1,4})?\z/

  has_one_attached :avatar do |foto|
    foto.variant :striscione, resize_to_fill: [ 1200, 240 ], saver: { strip: true }
  end

  has_many :condominos, dependent: :destroy
  has_many :users, through: :condominos
  has_many :requests, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :events, dependent: :destroy
  belongs_to :folder_owner, class_name: "User", optional: true

  normalizes :nome, :comune, :indirizzo, with: ->(testo) { testo.squish }
  validates :nome, :comune, presence: true, length: { maximum: 60 }
  validates :indirizzo, presence: true, length: { maximum: 120 }, format: { with: INDIRIZZO, message: "deve avere via e numero civico, per esempio Via Tiburtina 214" }

  before_validation -> { self.flat_code ||= self.class.nuovo_codice }, on: :create
  before_validation -> { self.comune_chiave = self.class.chiave(comune.to_s) }

  geocoded_by :address
  after_validation :trova_coordinate, if: -> { errors.none? && (indirizzo_changed? || comune_changed?) }

  scope :per_nome, -> { order(Arel.sql("lower(nome)")) }
  scope :nel_comune, ->(comune) { where(comune_chiave: chiave(comune)) }

  # «FORLI» trova anche «Forlì».
  def self.chiave(testo) = I18n.transliterate(testo.squish.tr("’", "'")).downcase

  # I più vicini a un punto: { id => chilometri }. La distanza si calcola qui perché quella di SQLite è approssimativa.
  def self.vicini(punto, km, quanti)
    within_bounding_box(Geocoder::Calculations.bounding_box(punto, km)).pluck(:id, :latitude, :longitude)
      .map { |id, *posto| [ id, Geocoder::Calculations.distance_between(punto, posto) ] }
      .select { |_, distanza| distanza <= km }.min_by(quanti, &:last).to_h
  end

  def self.nuovo_codice
    loop do
      codice = Array.new(8) { ALFABETO.sample(random: SecureRandom) }.join
      return codice unless exists?(flat_code: codice)
    end
  end

  def self.con_codice(testo) = find_by(flat_code: testo.to_s.downcase.gsub(/[^a-z0-9]/, ""))

  # Chi ha creato il condominio ne diventa l'amministratore.
  def self.apri(attributi, creatore)
    new(attributi).tap do |condominio|
      condominio.condominos.build(user: creatore, is_condo_admin: true)
      condominio.save
    end
  end

  def address = [ indirizzo, comune, "Italia" ].compact_blank.join(", ")

  def cambia_codice! = update!(flat_code: self.class.nuovo_codice)

  def amministratori = condominos.where(is_condo_admin: true)

  # La cartella Drive si usa finché chi la possiede è un amministratore con Google collegato.
  def cartella? = folder_id.present? && folder_owner&.google? && folder_owner.amministra?(self) || false

  # Chi non vede ancora la sua parte della cartella Drive.
  def senza_cartella = condominos.where(permission_id: nil).where.not(user_id: folder_owner_id)

  private
    # Se il servizio degli indirizzi non risponde restano vuote: meglio che quelle dell'indirizzo di prima.
    def trova_coordinate
      self.latitude = self.longitude = nil
      geocode
    end
end
