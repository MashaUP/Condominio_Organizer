class Post < ApplicationRecord
  belongs_to :condominio
  belongs_to :user
  has_many :comments, dependent: :destroy

  normalizes :title, with: ->(testo) { testo.squish }
  validates :title, presence: true, length: { in: 3..80, allow_blank: true }
  validates :body, presence: true, length: { in: 3..5000, allow_blank: true }
end
