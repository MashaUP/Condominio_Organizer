class Users::RegistrationsController < Devise::RegistrationsController
  prepend_before_action :authenticate_scope!, only: %i[edit update destroy scollega_google]
  rate_limit to: 10, within: 1.hour, only: :create, with: -> { redirect_to new_user_registration_path, alert: "Troppe iscrizioni da qui: riprova tra un'ora." }

  # Scollega Google e dimentica i permessi salvati.
  def scollega_google
    current_user.scollega_google
    redirect_to edit_user_registration_path, notice: "Google scollegato. Per togliere del tutto il permesso vai nelle impostazioni del tuo account Google."
  end

  protected
    # La password attuale serve solo per cambiare indirizzo o password. Chi è entrato con Google non ne ha una.
    def update_resource(risorsa, parametri)
      sensibili = parametri[:password].present? || (parametri[:email].present? && parametri[:email].strip.downcase != risorsa.email)
      return risorsa.update_with_password(parametri) if sensibili && !risorsa.from_oauth?

      risorsa.update(parametri.slice(*%w[uname avatar togli_foto]))
    end

    def after_update_path_for(_risorsa) = edit_user_registration_path
end
