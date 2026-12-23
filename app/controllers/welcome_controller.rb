class WelcomeController < ApplicationController
  skip_before_action :authenticate_user!
  skip_authorization_check

  def index
    return unless user_signed_in?
    flash.keep
    redirect_to case
    when current_user.is_admin? then admin_path
    when current_user.condominos.exists? then condominios_path
    else enter_path
    end
  end
end
