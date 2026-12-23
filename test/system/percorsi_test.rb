require "application_system_test_case"

# I percorsi principali, cliccando nelle pagine come farebbe una persona.
class PercorsiTest < ApplicationSystemTestCase
  test "iscriversi, creare il condominio, invitare un vicino, scriversi in bacheca" do
    visit root_path
    within("main") { click_on "Iscriviti" }
    fill_in "Nome", with: "Capo"
    fill_in "Email", with: "capo@example.com"
    fill_in "Password", with: PASSWORD
    fill_in "Ripeti la password", with: PASSWORD
    within("main") { click_on "Iscriviti" }
    assert_text "Iscrizione completata"

    click_on "Crea un condominio"
    fill_in "Nome del condominio", with: "Palazzo Verdi"
    fill_in "Città", with: "Roma"
    fill_in "Indirizzo", with: "Via Verdi 12"
    attach_file "Foto del palazzo (facoltativa)", file_fixture("foto.jpg")
    click_on "Crea il condominio"
    assert_text "Condominio creato"
    assert_selector "img.striscione"
    casa = Condominio.last

    click_on "Persone (1)"
    click_on "Invita per email"
    fill_in "Indirizzo email", with: "anna@example.com"
    click_on "Manda l'invito"
    assert_text "Invito mandato a anna@example.com."
    invito = URI(URI.extract(ActionMailer::Base.deliveries.last.body.decoded, "http").first)

    using_session("Anna") do
      visit invito.request_uri
      within("main") { click_on "Iscriviti" }
      fill_in "Nome", with: "Anna"
      fill_in "Email", with: "anna@example.com"
      fill_in "Password", with: PASSWORD
      fill_in "Ripeti la password", with: PASSWORD
      within("main") { click_on "Iscriviti" }
      assert_field "Codice", with: casa.flat_code
      click_on "Entra"
      assert_text "Benvenuto in Palazzo Verdi."
      fill_in "Titolo", with: "Ascensore fermo"
      fill_in "Testo", with: "Da stamattina."
      click_on "Pubblica"
      assert_text "Pubblicato in bacheca."
      assert_no_text "Codice d'invito"
    end

    visit condominio_path(casa)
    within(".foglio") { click_on "Commenta" }
    fill_in "Il tuo commento", with: "Chiamo l'assistenza"
    click_on "Pubblica il commento"
    assert_text "1 commento"
    click_on "Palazzo Verdi"
    dismiss_confirm("Eliminare «Ascensore fermo» e i suoi commenti?") { within(".foglio") { click_on "Elimina" } }
    assert_selector ".foglio"
    accept_confirm { within(".foglio") { click_on "Elimina" } }
    assert_text "Avviso eliminato."
    assert_text "La bacheca è vuota"
  end

  test "chiedere di entrare cercando la città, e farsi accettare" do
    capo, anna = crea_utente("Capo"), crea_utente("Anna")
    crea_condominio(capo, comune: "Forlì")
    accedi capo
    assert_no_selector ".testata .numero"

    dal_browser_di(anna) do
      fill_in "Città", with: "forli"
      click_on "Cerca"
      click_on "Chiedi di entrare"
      assert_text "Richiesta mandata"
    end

    visit root_path
    assert_selector ".testata .numero", text: "1"
    click_on "Richieste"
    click_on "Accetta"
    assert_text "Anna è entrato in Palazzo Verdi."
    assert_no_selector ".testata .numero"
  end

  test "trovare il condominio dalla propria posizione" do
    casa = crea_condominio(crea_utente("Capo"))
    casa.update_columns(latitude: 41.9009, longitude: 12.5020)
    accedi crea_utente("Anna")
    comando "Emulation.setGeolocationOverride", latitude: 41.896, longitude: 12.482, accuracy: 20
    permetti "geolocation"
    select "5 km", from: "Oppure entro"
    click_on "Usa la mia posizione"
    assert_text "Via Verdi 12, Roma, a 1,7 km"
  end

  test "se la posizione è negata si dice che cosa fare" do
    accedi crea_utente("Anna")
    comando "Browser.setPermission", permission: { name: "geolocation" }, setting: "denied", browserContextId: page.driver.current_page.context_id
    click_on "Usa la mia posizione"
    assert_text "Posizione non disponibile: cerca per città."
  end

  test "segnare un evento, trovarlo sul calendario, spostarlo ed eliminarlo" do
    capo = crea_utente("Capo")
    casa = crea_condominio(capo, crea_utente("Anna"))
    accedi capo
    visit condominio_path(casa)
    click_on "Segna un evento"
    select "Assemblea", from: "Tipo"
    fill_in "Titolo", with: "Assemblea ordinaria"
    fill_in "Quando", with: Time.zone.local(2027, 3, 1, 18, 30)
    click_on "Segna l'evento"
    assert_text "lunedì 1 marzo 2027, ore 18:30"

    visit condominio_path(casa, mese: "2027-02")
    click_on "Mese successivo"
    click_on "1: Assemblea ordinaria"
    click_on "Modifica"
    fill_in "Quando", with: Time.zone.local(2027, 3, 2, 18, 30)
    click_on "Salva le modifiche"
    assert_text "martedì 2 marzo 2027, ore 18:30"
    accept_confirm { click_on "Elimina" }
    assert_text "Niente in programma."
    assert_equal 2, ActionMailer::Base.deliveries.size
  end

  test "collegare Google, creare la cartella Drive e mandare un file a un condomino" do
    capo, anna = crea_utente("Capo", email: "capo@gmail.com"), crea_utente("Anna")
    casa = crea_condominio(capo, anna)
    OmniAuth.config.mock_auth[:google_oauth2] = auth_google(uid: "uid-capo", email: "capo@gmail.com")
    accedi capo
    visit condominio_path(casa)
    click_on "Collega prima il tuo account Google"
    click_on "Collega Google"
    assert_text "Google collegato."
    visit condominio_path(casa)
    click_on "Crea la cartella Drive"
    assert_text "Cartella creata nel tuo Drive"
    assert_link "Apri la cartella del condominio", href: Cartelle.indirizzo(casa.reload.folder_id)

    find("summary", text: "Scrivi un avviso").click unless page.has_field?("Titolo", wait: 0)
    fill_in "Titolo", with: "Verbale"
    fill_in "Testo", with: "Ecco il verbale."
    attach_file "File per la cartella Drive (facoltativo, al massimo 20 MB)", file_fixture("foto.jpg")
    check "Anna"
    click_on "Pubblica"
    assert_text "Il file è nella cartella Drive."
    assert_equal [ iscrizione(anna, casa).folder_id ], GOOGLE.file.values.last["parents"]
  end

  test "cedere il ruolo, poi uscire dal condominio" do
    capo, anna = crea_utente("Capo"), crea_utente("Anna")
    casa = crea_condominio(capo, anna)
    accedi capo
    visit condominio_condominos_path(casa)
    select "Anna", from: "Cedi il ruolo a"
    accept_confirm { click_on "Cedi" }
    assert_text "Hai ceduto il ruolo di amministratore a Anna."
    accept_confirm("Uscire da Palazzo Verdi?") { within("main") { click_on "Esci" } }
    assert_text "Sei uscito da Palazzo Verdi."
    assert anna.amministra?(casa)
  end

  test "lo staff cerca un utente e lo elimina" do
    %w[Anna Bruno].each { |nome| crea_utente(nome) }
    accedi crea_utente("Staff", is_admin: true)
    fill_in "Nome o email", with: "bru"
    click_on "Cerca"
    assert_no_text "Anna"
    accept_confirm { click_on "Elimina" }
    assert_text "L'account di Bruno è stato eliminato."
    assert_not User.exists?(uname: "Bruno")
  end

  test "un doppio clic non pubblica due volte" do
    anna = crea_utente("Anna")
    casa = crea_condominio(crea_utente("Capo"), anna)
    accedi anna
    visit condominio_path(casa)
    fill_in "Titolo", with: "Una volta sola"
    fill_in "Testo", with: "Testo"
    page.execute_script("const m = document.querySelector('#scrivi form'); m.requestSubmit(); m.requestSubmit();")
    assert_text "Pubblicato in bacheca."
    assert_equal 1, Post.count
  end

  test "copiare il codice e il report" do
    capo = crea_utente("Capo")
    casa = crea_condominio(capo)
    accedi capo
    permetti "clipboardReadWrite", "clipboardSanitizedWrite"
    visit condominio_path(casa)
    click_on "Copia"
    assert_button "Copiato"
    assert_equal casa.flat_code, page.evaluate_async_script("navigator.clipboard.readText().then(arguments[0])")
    visit stato_path
    click_on "Copia il report"
    assert_button "Copiato"
    assert_match(/\ACondominioOrganizer \d/, page.evaluate_async_script("navigator.clipboard.readText().then(arguments[0])"))
  end
end
