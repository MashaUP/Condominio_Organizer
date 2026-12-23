Devise.setup do |config|
  require "devise/orm/active_record"

  config.mailer_sender = Rails.configuration.x.posta.mittente
  config.parent_mailer = "ApplicationMailer"

  config.case_insensitive_keys = [ :email ]
  config.strip_whitespace_keys = [ :email ]
  config.skip_session_storage = [ :http_auth ]
  config.stretches = Rails.env.test? ? 1 : 12
  config.password_length = 8..72
  config.email_regexp = URI::MailTo::EMAIL_REGEXP
  config.reset_password_within = 6.hours
  config.timeout_in = 2.hours
  config.expire_all_remember_me_on_sign_out = true
  config.sign_out_via = :delete
  # Chi sbaglia non deve capire se l'indirizzo è iscritto.
  config.paranoid = true

  config.responder.error_status = :unprocessable_content
  config.responder.redirect_status = :see_other

  # `drive.file` dà accesso solo alle cartelle create da qui, non a tutto il Drive.
  # Senza `access_type` e `prompt` Google non consegna il token di rinnovo.
  config.omniauth :google_oauth2, ENV["GOOGLE_API_ID"], ENV["GOOGLE_API_SECRET"],
    scope: "email,profile,calendar.events,gmail.send,drive.file",
    access_type: "offline",
    prompt: "consent"
end

OmniAuth.config.logger = Rails.logger
