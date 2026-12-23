class Users::SessionsController < Devise::SessionsController
  rate_limit to: 10, within: 5.minutes, only: :create, with: -> { redirect_to new_user_session_path, alert: "Troppi tentativi: riprova tra cinque minuti." }
end
