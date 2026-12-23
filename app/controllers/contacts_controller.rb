class ContactsController < ApplicationController
  skip_before_action :authenticate_user!
  skip_authorization_check
  rate_limit to: 5, within: 1.hour, only: :create, with: -> { redirect_to new_contact_path, alert: "Hai già scritto più volte: riprova tra un'ora." }

  def new
    @contact = Contact.new(name: current_user&.uname, email: current_user&.email)
  end

  def create
    @contact = Contact.new(params.expect(contact: %i[name email message nickname]))
    return render :new, status: :unprocessable_content unless @contact.valid?

    # A chi compila il campo nascosto si risponde come se fosse andato tutto bene.
    Posta.invia(CondominioMailer.contatto(@contact)) unless @contact.trappola?
    redirect_to root_path, notice: "Messaggio inviato. Ti risponderemo all'indirizzo che hai scritto."
  rescue Posta::Errore => errore
    flash.now[:alert] = errore.message
    render :new, status: :unprocessable_content
  end
end
