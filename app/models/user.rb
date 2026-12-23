class User < ApplicationRecord
  include ConImmagine

  devise :database_authenticatable, :registerable, :recoverable, :rememberable, :validatable, :timeoutable,
    :omniauthable, omniauth_providers: %i[google_oauth2]

  # I permessi di Google stanno nel database solo cifrati.
  encrypts :google_token, :google_refresh_token

  has_one_attached :avatar do |foto|
    foto.variant :piccola, resize_to_fill: [ 96, 96 ], saver: { strip: true }
  end

  # L'ordine conta: uscendo dai condomini si passa il ruolo di amministratore, poi spariscono post e commenti.
  has_many :condominos, dependent: :destroy
  has_many :condominios, through: :condominos
  has_many :requests, dependent: :destroy
  has_many :comments, dependent: :destroy
  has_many :posts, dependent: :destroy
  has_many :events, dependent: :nullify
  has_many :cartelle, class_name: "Condominio", foreign_key: :folder_owner_id, dependent: :nullify, inverse_of: :folder_owner

  normalizes :uname, with: ->(nome) { nome.squish }
  validates :uname, presence: true, length: { maximum: 40 }

  scope :per_nome, -> { order(Arel.sql("lower(uname)")) }

  # Trova o crea l'account di chi entra con Google. Se l'indirizzo è già di un account con password non lo apre:
  # quell'indirizzo potrebbe averlo scritto qualcun altro. Si collega dalla pagina «Account», dopo l'accesso.
  def self.da_google(auth)
    utente = find_by(google_uid: auth.uid) || new(
      google_uid: auth.uid, email: auth.info.email, uname: auth.info.name.to_s.first(40).presence || auth.info.email,
      password: Devise.friendly_token(40), from_oauth: true
    )
    utente.collega_google(auth)
    utente
  end

  def collega_google(auth)
    butta_permessi_illeggibili
    self.google_uid = auth.uid
    self.google_token = auth.credentials.token
    self.google_scade_il = Time.zone.at(auth.credentials.expires_at) if auth.credentials.expires_at
    # Google lo manda solo quando si dà il consenso: se manca, resta quello di prima.
    self.google_refresh_token = auth.credentials.refresh_token if auth.credentials.refresh_token.present?
    save
  end

  def scollega_google
    butta_permessi_illeggibili
    update!(google_token: nil, google_refresh_token: nil, google_scade_il: nil, google_uid: (google_uid if from_oauth?))
  end

  # Può mandare email e creare eventi e cartelle dal suo account Google?
  def google?
    butta_permessi_illeggibili
    google_refresh_token.present? && GoogleApi.attiva?
  end

  def amministra?(condominio) = condominos.exists?(condominio: condominio, is_condo_admin: true)

  private
    # Se SECRET_KEY_BASE è cambiata i permessi salvati non si decifrano più: Google risulta scollegato, il resto funziona.
    def butta_permessi_illeggibili
      [ google_token, google_refresh_token ]
    rescue ActiveRecord::Encryption::Errors::Base
      self.class.where(id:).update_all(google_token: nil, google_refresh_token: nil, google_scade_il: nil)
      reload
    end
end
