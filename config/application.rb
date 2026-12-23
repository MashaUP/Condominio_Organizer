require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)
require_relative "../lib/progetto"

module CondominioOrganizer
  class Application < Rails::Application
    config.load_defaults 8.1
    config.autoload_lib(ignore: %w[assets tasks progetto.rb])

    config.i18n.available_locales = [ :it ]
    config.i18n.default_locale = :it
    config.time_zone = "Rome"
    config.beginning_of_week = :monday

    # Il campo sbagliato tiene la sua etichetta: l'errore è scritto in cima al modulo.
    config.action_view.field_error_proc = ->(html, _) { html }

    # Quello che dipende dalle variabili d'ambiente si decide all'avvio: le prove le cambiano dopo aver caricato questo file.
    initializer :variabili_di_ambiente, before: :load_environment_config, group: :all do
      # L'indirizzo pubblico del sito, usato nelle email e nel ritorno da Google.
      sito = config.x.indirizzo = URI(ENV.fetch("APP_URL", "http://localhost:3000"))
      config.action_mailer.default_url_options = { host: sito.host, protocol: sito.scheme, port: (sito.port unless sito.port == sito.default_port) }.compact

      # La posta parte dalla casella di servizio. Senza password: in sviluppo i messaggi finiscono in tmp/mails,
      # in produzione l'invio è spento e il sito lo dice.
      casella = config.x.posta.casella = ENV["EMAIL_DI_SERVIZIO"].presence
      config.x.posta.mittente = "CondominioOrganizer <#{casella || "condominio@example.com"}>"
      if Rails.env.test?
        config.action_mailer.delivery_method = :test
      elsif casella && ENV["PASSWORD_EMAIL_SENDER"].present?
        config.action_mailer.delivery_method = :smtp
        config.action_mailer.smtp_settings = {
          address: ENV.fetch("SMTP_ADDRESS", "smtp.gmail.com"), port: ENV.fetch("SMTP_PORT", 587).to_i,
          user_name: casella, password: ENV["PASSWORD_EMAIL_SENDER"],
          authentication: :plain, enable_starttls: true, open_timeout: 10, read_timeout: 10
        }
      elsif Rails.env.development?
        config.action_mailer.delivery_method = :file
        config.action_mailer.file_settings = { location: Rails.root.join("tmp/mails") }
      else
        config.action_mailer.perform_deliveries = false
      end
      config.x.posta.attiva = config.action_mailer.perform_deliveries != false
    end

    # Le chiavi che cifrano i permessi di Google nel database si ricavano da SECRET_KEY_BASE.
    config.before_initialize do |app|
      app.config.active_record.encryption.merge!(
        primary_key: app.key_generator.generate_key("permessi primaria", 32).unpack1("H*"),
        deterministic_key: app.key_generator.generate_key("permessi deterministica", 32).unpack1("H*"),
        key_derivation_salt: app.key_generator.generate_key("permessi sale", 32).unpack1("H*")
      )
    end
  end
end
