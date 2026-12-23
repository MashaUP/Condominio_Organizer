require "test_helper"

class AccountTest < ActionDispatch::IntegrationTest
  teardown { OmniAuth.config.mock_auth[:google_oauth2] = nil }

  def entra(email, password, **altro) = post(user_session_path, params: { user: { email:, password:, **altro } })

  # Il pulsante «Accedi con Google» e la risposta di Google, che nelle prove è finta.
  def con_google(auth)
    OmniAuth.config.mock_auth[:google_oauth2] = auth
    post user_google_oauth2_omniauth_authorize_path
    follow_redirect!
  end

  test "iscriversi, uscire e rientrare" do
    post user_registration_path, params: { user: { uname: "Anna", email: "Anna@Example.com ", password: PASSWORD, password_confirmation: PASSWORD } }
    assert_avviso "Iscrizione completata. Ora entra nel tuo condominio."
    assert_equal "anna@example.com", User.last.email
    delete destroy_user_session_path
    assert_avviso "Sei uscito."
    entra "anna@example.com", PASSWORD
    assert_avviso "Bentornato."
  end

  test "un'iscrizione sbagliata dice che cosa correggere e non perde quello che era scritto" do
    crea_utente "Anna"
    post user_registration_path, params: { user: { uname: "Anna", email: "anna@example.com", password: "corta", password_confirmation: "diversa" } }
    assert_response :unprocessable_content
    assert_select ".avviso.male li", 3
    assert_select "input[name='user[email]'][value='anna@example.com']"
  end

  test "con la password sbagliata non si entra, e il messaggio non dice se l'indirizzo esiste" do
    crea_utente "Anna"
    [ [ "anna@example.com", "sbagliata" ], [ "nessuno@example.com", "sbagliata" ] ].each do |email, password|
      entra email, password
      assert_response :unprocessable_content
      assert_select ".avviso.male", text: "Email o password sbagliate."
    end
  end

  test "dopo dieci tentativi si aspetta" do
    crea_utente "Anna"
    10.times { entra "anna@example.com", "sbagliata" }
    entra "anna@example.com", PASSWORD
    assert_avviso "Troppi tentativi: riprova tra cinque minuti.", tipo: "male"
    travel 6.minutes
    entra "anna@example.com", PASSWORD
    assert_avviso "Bentornato."
  end

  test "dopo due ore senza fare niente si rientra" do
    sign_in crea_utente("Anna")
    get enter_path
    assert_response :success
    travel 2.hours + 1.minute
    get enter_path
    assert_avviso "È passato troppo tempo, accedi di nuovo per continuare.", tipo: "male"
  end

  test "nome e foto si cambiano subito, email e password chiedono la password attuale" do
    anna = crea_utente("Anna")
    sign_in anna
    put user_registration_path, params: { user: { uname: "Anna B.", email: anna.email, password: "", password_confirmation: "", current_password: "" } }
    assert_avviso "Modifiche salvate."
    assert_equal "Anna B.", anna.reload.uname

    put user_registration_path, params: { user: { uname: "Anna", email: "altra@example.com", current_password: "" } }
    assert_response :unprocessable_content
    assert_equal "anna@example.com", anna.reload.email

    put user_registration_path, params: { user: { uname: "Anna", email: "altra@example.com", password: "nuova-password", password_confirmation: "nuova-password", current_password: PASSWORD } }
    assert_avviso "Modifiche salvate."
    assert_equal "altra@example.com", anna.reload.email
    assert anna.valid_password?("nuova-password")
  end

  test "la foto si carica, si vede e si toglie" do
    sign_in crea_utente("Anna")
    put user_registration_path, params: { user: { uname: "Anna", avatar: fixture_file_upload("foto.jpg", "image/jpeg") } }
    assert_avviso "Modifiche salvate."
    assert_select "img.foto"
    get css_select("img.foto").first["src"]
    follow_redirect!
    assert_response :success
    assert_equal "image/jpeg", response.media_type

    put user_registration_path, params: { user: { uname: "Anna", togli_foto: "1" } }
    follow_redirect!
    assert_select "img.foto", 0
  end

  test "la foto servita non porta con sé la posizione in cui è stata scattata" do
    anna = crea_utente("Anna")
    originale = file_fixture("foto.jpg").binread
    assert_includes originale, "Exif", "la foto di prova deve avere i dati della fotocamera"
    anna.avatar.attach(io: StringIO.new(originale), filename: "foto.jpg", content_type: "image/jpeg")
    assert_not_includes anna.avatar.variant(:piccola).processed.download, "Exif"
  end

  test "un file che non è una foto viene rifiutato anche se dice di esserlo" do
    sign_in crea_utente("Anna")
    put user_registration_path, params: { user: { uname: "Anna", avatar: fixture_file_upload("finta.png", "image/png") } }
    assert_response :unprocessable_content
    assert_select ".avviso.male", text: /JPEG, PNG, GIF o WebP/
  end

  test "la password dimenticata si cambia dal link ricevuto per email" do
    anna = crea_utente("Anna")
    post user_password_path, params: { user: { email: "anna@example.com" } }
    assert_avviso "Se l'indirizzo è iscritto, tra qualche minuto arriva un'email con il link."
    email = ActionMailer::Base.deliveries.last
    assert_equal [ [ "anna@example.com" ], "Cambia la tua password" ], [ email.to, email.subject ]

    get URI.extract(email.body.decoded, "http").first
    assert_response :success
    put user_password_path, params: { user: { reset_password_token: css_select("#user_reset_password_token").first["value"], password: "nuova-password", password_confirmation: "nuova-password" } }
    assert_avviso "Password cambiata. Sei dentro."
    assert anna.reload.valid_password?("nuova-password")
  end

  test "chiedere la password di un indirizzo sconosciuto dà la stessa risposta e non manda niente" do
    post user_password_path, params: { user: { email: "nessuno@example.com" } }
    assert_avviso "Se l'indirizzo è iscritto, tra qualche minuto arriva un'email con il link."
    assert_empty ActionMailer::Base.deliveries
  end

  test "chi elimina l'account sparisce" do
    sign_in crea_utente("Anna")
    assert_difference("User.count", -1) { delete user_registration_path }
    assert_avviso "Il tuo account è stato eliminato."
  end

  test "la prima volta con Google crea l'account, la seconda lo ritrova" do
    assert_difference("User.count", 1) { con_google auth_google }
    assert_avviso "Accesso con Google riuscito."
    delete destroy_user_session_path
    assert_no_difference("User.count") { con_google auth_google }
    assert_avviso "Accesso con Google riuscito."
  end

  test "con Google non si entra nell'account con password di qualcun altro" do
    crea_utente("Anna", email: "anna@gmail.com")
    con_google auth_google(email: "anna@gmail.com")
    assert_avviso(/Esiste già un account con questo indirizzo/, tipo: "male")
    get edit_user_registration_path
    assert_redirected_to new_user_session_path
  end

  test "Google si collega e si scollega dalla pagina Account" do
    anna = crea_utente("Anna")
    sign_in anna
    con_google auth_google(uid: "uid-anna")
    assert_avviso "Google collegato."
    assert anna.reload.google?
    assert_select "#google button", text: "Scollega Google"
    delete user_google_path
    assert_avviso(/Google scollegato/)
    assert_equal [ nil, nil, nil ], anna.reload.values_at(:google_uid, :google_token, :google_refresh_token)
  end

  test "un account Google già collegato a un altro non si collega due volte" do
    crea_con_google("Bruno")
    sign_in crea_utente("Anna")
    con_google auth_google(uid: "uid-bruno")
    assert_avviso "Questo account Google è già collegato a un altro utente.", tipo: "male"
  end

  test "se su Google si annulla, si torna indietro con un messaggio" do
    con_google :access_denied
    assert_avviso "Google non ha completato il collegamento: riprova.", tipo: "male"
  end

  test "chi è nato con Google cambia il nome senza password" do
    con_google auth_google
    put user_registration_path, params: { user: { uname: "Nome Nuovo" } }
    assert_avviso "Modifiche salvate."
    assert_equal "Nome Nuovo", User.last.uname
  end
end
