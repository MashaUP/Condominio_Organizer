class Event < ApplicationRecord
  CATEGORIE = %w[generico assemblea pagamento].freeze
  # Quanto prima avvisare: una settimana per i pagamenti, un giorno per il resto.
  PREAVVISO = Hash.new(1.day).merge("pagamento" => 1.week).freeze

  belongs_to :condominio
  belongs_to :user, optional: true

  normalizes :titolo, with: ->(testo) { testo.squish }
  validates :titolo, presence: true, length: { maximum: 80 }
  validates :categoria, inclusion: { in: CATEGORIE }
  # Scrivendo «26» come anno il browser manda l'anno 26.
  validates :start_time, presence: true, comparison: { greater_than: Time.utc(2000), less_than: Time.utc(2100), message: "non è una data valida", allow_nil: true }

  scope :futuri, -> { where(start_time: Time.current..).order(:start_time) }
  scope :passati, -> { where(start_time: ...Time.current).order(start_time: :desc) }
  scope :del_mese, ->(giorno) { where(start_time: giorno.beginning_of_month.beginning_of_day..giorno.end_of_month.end_of_day).order(:start_time) }

  def fine = start_time + 1.hour
  def luogo = "#{condominio.nome}, #{condominio.indirizzo}, #{condominio.comune}"
  def oggetto = categoria == "generico" ? titolo : "#{categoria.capitalize}: #{titolo}"
  def preavviso = PREAVVISO[categoria]
end
