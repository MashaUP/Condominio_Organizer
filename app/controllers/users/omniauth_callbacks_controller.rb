class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  skip_before_action :authenticate_user!

  def google_oauth2
    auth = request.env["omniauth.auth"]
    user_signed_in? ? collega(auth) : entra(auth)
  end

  def failure
    redirect_to user_signed_in? ? edit_user_registration_path : new_user_session_path, alert: "Google non ha completato il collegamento: riprova."
  end

  private
    # Chi è già dentro sta collegando Google al suo account.
    def collega(auth)
      if User.where(google_uid: auth.uid).where.not(id: current_user.id).exists?
        redirect_to edit_user_registration_path, alert: "Questo account Google è già collegato a un altro utente."
      else
        current_user.collega_google(auth)
        redirect_to edit_user_registration_path, notice: "Google collegato."
      end
    end

    def entra(auth)
      utente = User.da_google(auth)
      if utente.persisted?
        flash[:notice] = "Accesso con Google riuscito."
        sign_in_and_redirect utente, event: :authentication
      elsif utente.errors.of_kind?(:email, :taken)
        redirect_to new_user_session_path, alert: "Esiste già un account con questo indirizzo. Entra con la password e collega Google dalla pagina Account."
      else
        redirect_to new_user_registration_path, alert: utente.errors.full_messages.to_sentence
      end
    end
end
