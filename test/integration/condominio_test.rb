require "test_helper"

class CondominioFlussiTest < ActionDispatch::IntegrationTest
  setup do
    @capo, @anna = crea_utente("Capo"), crea_utente("Anna")
  end

  test "creare un condominio, cambiarlo e vederlo tra i propri" do
    sign_in @capo
    post condominios_path, params: { condominio: { nome: "Casa Bella", comune: "Forlì", indirizzo: "Via Roma" } }
    assert_response :unprocessable_content
    assert_select ".avviso.male", text: /Indirizzo deve avere via e numero civico/
    assert_select "input[value='Casa Bella']"

    post condominios_path, params: { condominio: { nome: "Casa Bella", comune: "Forlì", indirizzo: "Via Roma 3" } }
    assert_avviso(/Condominio creato/)
    patch condominio_path(Condominio.last), params: { condominio: { nome: "Casa Nuova", avatar: fixture_file_upload("foto.jpg", "image/jpeg") } }
    assert_avviso "Modifiche salvate."
    assert_select "h1", "Casa Nuova"
    get css_select("img.striscione").first["src"]
    follow_redirect!
    assert_response :success
    get root_path
    follow_redirect!
    assert_select ".elenco .nome", text: "Casa Nuova"
  end

  test "si entra con il codice, scritto anche con spazi e maiuscole" do
    casa = crea_condominio(@capo)
    sign_in @anna
    post enter_path, params: { codice: " #{casa.flat_code.upcase} " }
    assert_avviso "Benvenuto in Palazzo Verdi."
    post enter_path, params: { codice: casa.flat_code }
    assert_avviso "Sei già iscritto a questo condominio."
    assert_equal 2, casa.condominos.count
  end

  test "i codici a caso si fermano dopo dieci tentativi" do
    casa = crea_condominio(@capo)
    sign_in @anna
    10.times { post enter_path, params: { codice: "sbagliato" } }
    assert_avviso "Codice sbagliato: controllalo con chi ti ha invitato.", tipo: "male"
    post enter_path, params: { codice: casa.flat_code }
    assert_avviso "Troppi codici sbagliati: riprova tra dieci minuti.", tipo: "male"
  end

  test "chi apre il link dell'invito si iscrive e ritrova il codice già scritto" do
    casa = crea_condominio(@capo)
    get enter_path(codice: casa.flat_code)
    assert_redirected_to new_user_session_path
    post user_registration_path, params: { user: { uname: "Nuova", email: "nuova@example.com", password: PASSWORD, password_confirmation: PASSWORD } }
    follow_redirect!
    assert_select "input[name=codice][value='#{casa.flat_code}']"
  end

  test "la città si trova anche senza accento, senza maiuscole e con l'apostrofo storto" do
    crea_condominio(@capo, nome: "Uno", comune: "Forlì")
    crea_condominio(@capo, nome: "Due", comune: "L'Aquila")
    sign_in @anna
    { "FORLI" => "Uno", "forlì" => "Uno", " l’aquila " => "Due" }.each do |cercata, trovato|
      get enter_path(comune: cercata)
      assert_select ".elenco .nome", { text: trovato, count: 1 }, cercata
    end
    get enter_path(comune: "Bologna")
    assert_select ".vuoto", text: /Nessun condominio trovato/
  end

  test "dalla posizione si trovano i più vicini, in ordine e con la distanza vera" do
    # Distanze da Piazza Venezia, Roma: circa 1,5, 24 e 57 km in linea d'aria.
    [ [ "Termini", 41.9009, 12.5020 ], [ "Ostia", 41.7325, 12.2780 ], [ "Latina", 41.4676, 12.9037 ] ].each do |nome, *posto|
      crea_condominio(@capo, nome:).update_columns(latitude: posto[0], longitude: posto[1])
    end
    sign_in @anna
    get enter_path(latitudine: "41.896", longitudine: "12.482", distanza: 50)
    assert_equal %w[Termini Ostia], css_select(".elenco .nome").map(&:text)
    assert_select ".elenco li", text: /a 1,7 km/
    get enter_path(latitudine: "41.896", longitudine: "12.482", distanza: 100)
    assert_equal %w[Termini Ostia Latina], css_select(".elenco .nome").map(&:text)
    get enter_path(latitudine: "abc", longitudine: "xyz", distanza: "-3")
    assert_response :success
  end

  test "chiedere di entrare, farsi accettare, uscire" do
    casa = crea_condominio(@capo)
    sign_in @anna
    post requests_path, params: { condominio_id: casa.id }
    assert_avviso(/Richiesta mandata/)
    post requests_path, params: { condominio_id: casa.id }
    assert_avviso(/ha già una richiesta in attesa/, tipo: "male")
    get enter_path(comune: "Roma")
    assert_select ".elenco .lato", text: "Richiesta in attesa"

    sign_in @capo
    get requests_path
    assert_select ".testata .numero", text: /\A1/
    patch accetta_request_path(Request.last)
    assert_avviso "Anna è entrato in Palazzo Verdi."
    assert_select ".testata .numero", 0

    sign_in @anna
    get condominio_path(casa)
    assert_response :success
    delete condominio_condomino_path(casa, iscrizione(@anna, casa))
    assert_avviso "Sei uscito da Palazzo Verdi."
  end

  test "una richiesta rifiutata si può rifare" do
    casa = crea_condominio(@capo)
    richiesta = casa.requests.create!(user: @anna)
    sign_in @capo
    delete request_path(richiesta)
    assert_avviso "Richiesta rifiutata."
    sign_in @anna
    post requests_path, params: { condominio_id: casa.id }
    assert_avviso(/Richiesta mandata/)
  end

  test "l'unico amministratore cede il ruolo solo indicando chi lo prende" do
    casa = crea_condominio(@capo, @anna)
    sign_in @capo
    patch cedi_condominio_condomino_path(casa, iscrizione(@capo, casa))
    assert_avviso(/Sei l'unico amministratore/, tipo: "male")
    patch cedi_condominio_condomino_path(casa, iscrizione(@capo, casa)), params: { erede_id: iscrizione(@anna, casa).id }
    assert_avviso "Hai ceduto il ruolo di amministratore a Anna."
    assert @anna.amministra?(casa)
    assert_not @capo.amministra?(casa)
  end

  test "l'erede deve essere del condominio" do
    casa = crea_condominio(@capo)
    altra = crea_condominio(@anna, nome: "Altra")
    sign_in @capo
    patch cedi_condominio_condomino_path(casa, iscrizione(@capo, casa)), params: { erede_id: iscrizione(@anna, altra).id }
    assert_avviso(/Sei l'unico amministratore/, tipo: "male")
  end

  test "cambiare il codice spegne quello di prima" do
    casa = crea_condominio(@capo)
    vecchio = casa.flat_code
    sign_in @capo
    patch codice_condominio_path(casa)
    assert_avviso "Nuovo codice: quello di prima non vale più."
    sign_in @anna
    post enter_path, params: { codice: vecchio }
    assert_avviso(/Codice sbagliato/, tipo: "male")
  end

  test "un condomino non vede il codice d'invito" do
    casa = crea_condominio(@capo, @anna)
    sign_in @anna
    get condominio_path(casa)
    assert_not_includes response.body, casa.flat_code
  end

  test "la facciata ha una finestra accesa per ogni condomino" do
    casa = crea_condominio(@capo, @anna)
    sign_in @anna
    get condominio_path(casa)
    assert_select ".facciata rect.accesa", 2
  end

  test "lo staff vede tutti i condomini e li cerca" do
    crea_condominio(@capo, nome: "Uno")
    crea_condominio(@capo, nome: "Due")
    sign_in crea_utente("Staff", is_admin: true)
    get root_path
    follow_redirect!
    assert_select "h1", "Pannello dello staff"
    get condominios_path(nome: "un")
    assert_equal %w[Uno], css_select(".elenco .nome").map(&:text)
    get condominios_path(nome: "%")
    assert_select ".elenco", 0
  end
end
