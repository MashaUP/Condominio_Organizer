class Users::PasswordsController < Devise::PasswordsController
  rate_limit to: 5, within: 1.hour, only: :create, with: -> { redirect_to new_user_session_path, alert: "Troppe richieste: riprova tra un'ora." }
end
