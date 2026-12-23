class ApplicationMailer < ActionMailer::Base
  default from: -> { Rails.configuration.x.posta.mittente }
  layout "mailer"
end
