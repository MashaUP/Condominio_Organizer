require "test_helper"

class PostaTest < ActionDispatch::IntegrationTest
  setup do
    @capo, @anna, @bruno = %w[Capo Anna Bruno].map { |nome| crea_utente(nome) }
    @casa = crea_condominio(@capo, @anna, @bruno)
    @attiva = Rails.configuration.x.posta.attiva
  end

  teardown { Rails.configuration.x.posta.attiva = @attiva }

  def arrivate = ActionMailer::Base.deliveries

  test "l'invito porta il codice e il link" do
    sign_in @capo
    post condominio_invito_path(@casa), params: { email: " nuova@example.com " }
    assert_avviso "Invito mandato a nuova@example.com."
    email = arrivate.sole
    assert_equal [ [ "nuova@example.com" ], [ "capo@example.com" ], [ "servizio@example.com" ] ], [ email.to, email.reply_to, email.from ]
    assert_includes email.body.decoded, "http://www.example.com/enter?codice=#{@casa.flat_code}"
  end

  test "un indirizzo sbagliato non parte" do
    sign_in @capo
    post condominio_invito_path(@casa), params: { email: "sbagliato\nBcc: altri@example.com" }
    assert_response :unprocessable_content
    assert_empty arrivate
  end

  test "il messaggio ai condomini arriva a chi è scelto, senza mostrare gli indirizzi agli altri" do
    sign_in @capo
    get new_condominio_comunicazione_path(@casa)
    assert_select "input[type=checkbox][checked]", 2
    dora = crea_utente("Dora")
    altra = crea_condominio(dora, nome: "Altra")
    post condominio_comunicazione_path(@casa), params: { comunicazione: { testo: "Domani manca l'acqua", destinatari: [ iscrizione(@anna, @casa).id, iscrizione(@bruno, @casa).id, iscrizione(dora, altra).id ] } }
    assert_avviso "Messaggio mandato a 2 persone."
    email = arrivate.sole
    assert_equal %w[anna@example.com bruno@example.com], email.bcc.sort
    assert_nil email.to
    assert_not_includes email.encoded, "anna@example.com", "gli indirizzi non finiscono nel testo spedito"
    assert_includes email.body.decoded, "Domani manca l'acqua"
  end

  test "senza testo o senza destinatari si resta sulla pagina" do
    sign_in @capo
    post condominio_comunicazione_path(@casa), params: { comunicazione: { testo: "" } }
    assert_response :unprocessable_content
    assert_select ".avviso.male li", 2
    assert_empty arrivate
  end

  test "l'amministratore scrive allo staff, lo staff agli amministratori" do
    sign_in @capo
    post condominio_comunicazione_path(@casa, a: "staff"), params: { comunicazione: { testo: "Serve aiuto" } }
    assert_avviso "Messaggio mandato allo staff del sito."
    assert_equal [ "servizio@example.com" ], arrivate.last.to

    sign_in crea_utente("Staff", is_admin: true)
    get new_admin_comunicazione_path
    assert_select "input[type=checkbox]", 1
    post admin_comunicazione_path, params: { comunicazione: { testo: "Manutenzione stasera", destinatari: [ @capo.id, @anna.id ] } }
    assert_avviso "Messaggio mandato a 1 amministratore."
    assert_equal [ "capo@example.com" ], arrivate.last.bcc
  end

  test "il modulo Scrivici funziona anche senza account; ai programmi risponde uguale ma non manda" do
    dati = { name: "Rita", email: "rita@example.com", message: "Come si entra?" }
    post contacts_path, params: { contact: dati }
    assert_avviso(/Messaggio inviato/)
    assert_equal [ "rita@example.com" ], arrivate.sole.reply_to
    post contacts_path, params: { contact: dati.merge(nickname: "robot") }
    assert_avviso(/Messaggio inviato/)
    assert_equal 1, arrivate.size
    post contacts_path, params: { contact: dati.merge(email: "no") }
    assert_response :unprocessable_content
  end

  test "con la posta spenta i pulsanti spariscono e il sito lo dice" do
    Rails.configuration.x.posta.attiva = false
    sign_in @capo
    get condominio_path(@casa)
    assert_select "a", text: "Scrivi a tutti", count: 0
    post condominio_invito_path(@casa), params: { email: "nuova@example.com" }
    assert_response :unprocessable_content
    assert_select ".avviso.male", text: /L'invio di email è spento/
    post condominio_events_path(@casa), params: { event: { categoria: "assemblea", titolo: "Assemblea", start_time: "2027-03-01T18:00" } }
    assert_avviso(/Nessuno è stato avvisato/, tipo: "male")
    get new_contact_path
    assert_select "form.modulo", 0
    assert_empty arrivate
  end
end
