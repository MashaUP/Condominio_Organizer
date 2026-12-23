class Admin::UtentiController < ApplicationController
  load_and_authorize_resource :utente, class: "User"

  def eleva
    @utente.update!(is_admin: true)
    redirect_to admin_path, notice: "#{@utente.uname} fa parte dello staff."
  end

  def destroy
    @utente.destroy!
    redirect_to admin_path, notice: "L'account di #{@utente.uname} è stato eliminato."
  end
end
