class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?
  # Ogni azione deve dire a chi è permessa: se una lo dimentica, le prove se ne accorgono.
  check_authorization unless: :devise_controller?

  # Si torna alla pagina di prima solo dopo un modulo. Da un link no: se anche quella pagina è vietata si girerebbe in tondo.
  rescue_from CanCan::AccessDenied do
    avviso = "Non hai il permesso di farlo."
    request.get? || request.head? ? redirect_to(root_path, alert: avviso) : redirect_back_or_to(root_path, alert: avviso, allow_other_host: false)
  end
  rescue_from ActiveRecord::RecordNotFound do
    redirect_to root_path, alert: "Quello che cerchi non c'è più."
  end

  private
    def configure_permitted_parameters
      devise_parameter_sanitizer.permit(:sign_up, keys: %i[uname])
      devise_parameter_sanitizer.permit(:account_update, keys: %i[uname avatar togli_foto])
    end

    # Google può non rispondere: l'operazione principale resta valida e l'avviso dice che cosa è mancato.
    def con_google(cosa)
      yield
      nil
    rescue GoogleApi::Errore => errore
      "#{cosa}: Google #{errore.message}."
    end

    def after_sign_in_path_for(risorsa) = stored_location_for(risorsa) || root_path
end
