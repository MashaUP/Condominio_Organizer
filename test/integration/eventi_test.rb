require "test_helper"

class EventiTest < ActionDispatch::IntegrationTest
  setup do
    @capo, @anna = crea_utente("Capo"), crea_utente("Anna")
    @casa = crea_condominio(@capo, @anna)
    sign_in @capo
  end

  def crea(**altro) = post(condominio_events_path(@casa), params: { event: { categoria: "pagamento", titolo: "Seconda rata", start_time: "2027-03-01T18:00", **altro } })
  def calendario = Icalendar::Calendar.parse(ActionMailer::Base.deliveries.last.attachments.sole.decoded).sole.events.sole

  test "senza Google i condomini ricevono l'evento per email, da mettere nel calendario" do
    crea
    assert_avviso "Evento creato."
    assert_select "dd", text: "lunedì 1 marzo 2027, ore 18:00"
    email = ActionMailer::Base.deliveries.sole
    assert_equal [ [ "anna@example.com" ], "Pagamento: Seconda rata – 1 marzo 2027" ], [ email.bcc, email.subject ]
    voce = calendario
    assert_equal Time.utc(2027, 3, 1, 17), voce.dtstart.to_time.utc, "in Italia sono le 18"
    assert_equal "Palazzo Verdi, Via Verdi 12, Roma", voce.location
    assert_equal "-P7D", voce.alarms.sole.trigger.value_ical, "per i pagamenti l'avviso è una settimana prima"
  end

  test "un evento generico si chiama solo con il suo titolo" do
    crea(categoria: "generico", titolo: "Pulizia scale")
    assert_equal "Pulizia scale – 1 marzo 2027", ActionMailer::Base.deliveries.sole.subject
  end

  test "una modifica aggiorna lo stesso evento nel calendario di chi l'ha ricevuto" do
    crea
    prima = calendario
    travel 1.minute
    patch condominio_event_path(@casa, Event.last), params: { event: { start_time: "2027-03-02T18:00" } }
    assert_avviso "Evento modificato."
    assert_equal prima.uid, calendario.uid
    assert_operator calendario.sequence.to_i, :>, prima.sequence.to_i
  end

  test "una data mancante o impossibile viene spiegata" do
    crea(start_time: "")
    assert_response :unprocessable_content
    assert_select ".avviso.male li", 1
    crea(start_time: "0027-03-01T18:00")
    assert_select ".avviso.male", text: /non è una data valida/
    assert_equal 0, Event.count
  end

  test "il calendario segna i giorni con un evento e si sfoglia" do
    crea
    crea(titolo: "Assemblea", start_time: "2027-03-01T20:00")
    get condominio_path(@casa, mese: "2027-03")
    assert_select ".mese strong", text: "marzo 2027"
    assert_select ".mese a.segnato[title='Seconda rata, Assemblea']", text: "1"
    assert_select ".mese a.segnato", 1
    get css_select("a[aria-label='Mese successivo']").first["href"]
    assert_select ".mese strong", text: "aprile 2027"
    get condominio_path(@casa, mese: "qualcosa")
    assert_response :success
  end

  test "con Google l'evento va sul calendario di chi lo crea, con i condomini invitati" do
    @capo.collega_google(auth_google(uid: "uid-capo"))
    crea
    assert_avviso "Evento creato."
    assert_empty ActionMailer::Base.deliveries, "gli inviti li manda Google"
    evento = GOOGLE.eventi.values.sole
    assert_equal [ "Pagamento: Seconda rata", [ { "email" => "anna@example.com" } ], false ], evento.values_at("summary", "attendees", "guestsCanSeeOtherGuests")
    assert_equal({ "dateTime" => "2027-03-01T18:00:00+01:00", "timeZone" => "Europe/Rome" }, evento["start"])
    assert_not evento.key?("recurrence"), "un pagamento non si ripete da solo"

    patch condominio_event_path(@casa, Event.last), params: { event: { titolo: "Terza rata" } }
    assert_equal "Pagamento: Terza rata", GOOGLE.eventi.values.sole["summary"]
    delete condominio_event_path(@casa, Event.last)
    assert_avviso "Evento eliminato."
    assert_empty GOOGLE.eventi
  end

  test "se Google non risponde l'evento resta nel sito e si dice che cosa manca" do
    @capo.collega_google(auth_google(uid: "uid-capo"))
    GOOGLE.guasta("/calendar/", 503)
    crea
    assert_avviso "L'evento non è su Google Calendar: Google ha risposto con un errore (503).", tipo: "male"
    assert_equal 1, Event.count
    # Alla prima modifica ci va.
    patch condominio_event_path(@casa, Event.last), params: { event: { titolo: "Terza rata" } }
    assert_equal 1, GOOGLE.eventi.size
  end
end
