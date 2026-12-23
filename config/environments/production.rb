require "active_support/core_ext/integer/time"

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false

  config.action_controller.perform_caching = true
  # Un processo solo: la memoria basta per i limiti ai tentativi.
  config.cache_store = :memory_store
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }
  config.active_storage.service = :local

  # Con un indirizzo https (davanti c'è un proxy che gestisce il certificato) tutto passa da lì.
  # Con http://localhost il sito si prova sul proprio computer.
  sicuro = config.x.indirizzo.scheme == "https"
  config.assume_ssl = sicuro
  config.force_ssl = sicuro
  config.ssl_options = { hsts: { subdomains: false }, redirect: { exclude: ->(request) { request.path == "/up" } } }

  config.log_tags = [ :request_id ]
  config.logger = ActiveSupport::TaggedLogging.logger(STDOUT)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")
  config.silence_healthcheck_path = "/up"
  config.active_support.report_deprecations = false

  config.i18n.fallbacks = true
  config.active_record.dump_schema_after_migration = false
  config.active_record.attributes_for_inspect = [ :id ]

  config.hosts = [ config.x.indirizzo.host, ("127.0.0.1" if config.x.indirizzo.host == "localhost") ].compact
  config.host_authorization = {
    exclude: ->(request) { request.path == "/up" },
    response_app: ->(_env) { [ 403, { "content-type" => "text/plain; charset=utf-8" }, [ "Questo indirizzo non è quello del sito. Aprilo da #{config.x.indirizzo}\n" ] ] }
  }
end
