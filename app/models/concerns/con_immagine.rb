# Una foto caricata dall'utente: solo formati comuni e al massimo 5 MB.
module ConImmagine
  extend ActiveSupport::Concern

  FORMATI = %w[image/jpeg image/png image/gif image/webp].freeze
  PESO_MASSIMO = 5.megabytes

  included do
    attribute :togli_foto, :boolean, default: false
    before_validation -> { self.avatar = nil }, if: -> { togli_foto && attachment_changes["avatar"].nil? }
    validate :immagine_accettabile
  end

  private
    def immagine_accettabile
      return unless attachment_changes["avatar"].is_a?(ActiveStorage::Attached::Changes::CreateOne)
      errors.add(:avatar, "deve essere JPEG, PNG, GIF o WebP") unless FORMATI.include?(avatar.blob.content_type)
      errors.add(:avatar, "può pesare al massimo 5 MB") if avatar.blob.byte_size > PESO_MASSIMO
    end
end
