require "test_helper"

class SitoTest < ActionDispatch::IntegrationTest
  GITHUB = "/github/MashaUP/Condominio_Organizer/main"

  setup { Progetto.azzera }
  teardown { Progetto.azzera }

  test "la pagina iniziale è aperta a tutti, il resto chiede l'accesso" do
    get root_path
    assert_response :success
    assert_select ".piede", text: /Versione #{Regexp.escape(Progetto::VERSIONE)}/
    [ condominios_path, enter_path, requests_path, stato_path, admin_path, edit_user_registration_path ].each do |pagina|
      get pagina
      assert_redirected_to new_user_session_path, pagina
    end
  end

  test "Cerca aggiornamento dice se c'è una versione nuova" do
    sign_in crea_utente("Anna")
    GOOGLE.pagine["#{GITHUB}/version.json"] = { version: "99.0.0", notes: [ "Una novità", "<b>due</b>" ] }.to_json
    post stato_path
    assert_select ".avviso.bene", text: /È uscita la versione 99\.0\.0/
    assert_select ".avviso.bene li", text: "<b>due</b>"
  end

  test "Cerca aggiornamento dice se la versione è l'ultima o se il controllo non riesce" do
    sign_in crea_utente("Anna")
    GOOGLE.pagine["#{GITHUB}/version.json"] = { version: Progetto::VERSIONE }.to_json
    post stato_path
    assert_select ".avviso.bene", text: "È la versione più recente."
    { nil => /version\.json non si trova/, "non è json" => /GitHub/, '{"version":"tre"}' => /GitHub/ }.each do |risposta, messaggio|
      Progetto.azzera
      risposta ? GOOGLE.pagine["#{GITHUB}/version.json"] = risposta : GOOGLE.pagine.clear
      post stato_path
      assert_select ".avviso.male", text: messaggio
    end
  end

  test "i link si cambiano da links.json, ma solo verso i siti previsti" do
    sign_in crea_utente("Anna")
    GOOGLE.pagine["#{GITHUB}/version.json"] = { version: Progetto::VERSIONE }.to_json
    GOOGLE.pagine["#{GITHUB}/links.json"] = { links: {
      kofi: { url: "https://ko-fi.com/mashaup", enabled: true, label: "Offri un caffè" },
      discord: { url: "https://sito-sbagliato.example/", enabled: true }
    } }.to_json
    post stato_path
    assert_select ".piede a[href='https://ko-fi.com/mashaup']", text: "Offri un caffè"
    assert_select ".piede a[href*='discord.gg']", 1
    assert_not_includes response.body, "sito-sbagliato"
  end

  test "il report non contiene dati personali" do
    anna = crea_con_google("Anna")
    casa = crea_condominio(anna)
    sign_in anna
    get stato_path
    report = css_select("#report").text
    assert_match(/CondominioOrganizer #{Regexp.escape(Progetto::VERSIONE)}/, report)
    assert_match(/condomini 1, da amministratore 1/, report)
    [ anna.uname, anna.email, casa.nome, casa.flat_code, "chiave-di-prova", "id-di-prova" ].each { |dato| assert_not_includes report, dato }
  end

  test "le pagine accettano solo script e stili del sito e non si incorniciano altrove" do
    get root_path
    politica = response.headers["Content-Security-Policy"]
    assert_includes politica, "default-src 'self'"
    assert_includes politica, "frame-ancestors 'none'"
    assert_no_match(/unsafe/, politica)
    assert_select "script:not([src]), [style], [onclick]", 0
  end

  test "nessuno può caricare file senza passare dai moduli" do
    assert_no_difference("ActiveStorage::Blob.count") do
      post "/rails/active_storage/direct_uploads", params: { blob: { filename: "x", byte_size: 1, checksum: "x", content_type: "text/plain" } }, as: :json
    end
    assert_response :not_found
  end

  test "ogni pagina ha un titolo e una sola intestazione principale" do
    capo = crea_utente("Capo")
    casa = crea_condominio(capo, crea_utente("Anna"))
    avviso = casa.posts.create!(user: capo, title: "Avviso", body: "Testo")
    evento = casa.events.create!(user: capo, categoria: "generico", titolo: "Evento", start_time: 1.day.from_now)
    pubbliche = [ root_path, new_user_session_path, new_user_registration_path, new_user_password_path, new_contact_path ]
    interne = [ condominios_path, new_condominio_path, condominio_path(casa), edit_condominio_path(casa), condominio_condominos_path(casa), new_condominio_invito_path(casa),
      new_condominio_comunicazione_path(casa), condominio_events_path(casa), new_condominio_event_path(casa), condominio_event_path(casa, evento), edit_condominio_event_path(casa, evento),
      post_path(avviso), enter_path, requests_path, edit_user_registration_path, stato_path ]
    titoli = (pubbliche + interne).map do |pagina|
      sign_in capo if pagina == interne.first
      get pagina
      assert_response :success, pagina
      assert_select "h1", 1, pagina
      css_select("title").text
    end
    assert_equal titoli.uniq, titoli
  end
end
