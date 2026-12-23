require "test_helper"

class GoogleApiTest < ActiveSupport::TestCase
  setup { @capo = crea_con_google("Capo") }

  def chiama = GoogleApi.new(@capo).post("#{GoogleApi::BASE}/drive/v3/files", json: { name: "Prova" })
  def rinnovi = GOOGLE.chiamate.count { |c| c.percorso == "/token" }

  test "il token valido si usa così com'è" do
    chiama
    assert_equal [ 0, "buono" ], [ rinnovi, GOOGLE.chiamate.last.token ]
  end

  test "il token scaduto si rinnova da solo e resta salvato" do
    @capo.update!(google_scade_il: 1.minute.ago)
    chiama
    assert_equal 1, rinnovi
    assert_equal GOOGLE.chiamate.last.token, @capo.reload.google_token
    assert @capo.google_scade_il.after?(50.minutes.from_now)
    chiama
    assert_equal 1, rinnovi, "il secondo giro usa quello nuovo"
  end

  test "se Google annulla il token prima del tempo se ne chiede un altro, una volta sola" do
    @capo.update!(google_token: "annullato")
    assert chiama["id"]
    assert_equal 1, rinnovi

    2.times { GOOGLE.guasta("/drive/", 401) }
    errore = assert_raises(GoogleApi::Errore) { chiama }
    assert_equal 401, errore.stato
    assert_equal 2, rinnovi
  end

  test "se il permesso è stato tolto dall'account Google si scollega, e il sito lo dice" do
    GOOGLE.revocato = true
    @capo.update!(google_scade_il: 1.minute.ago)
    errore = assert_raises(GoogleApi::Errore) { chiama }
    assert_equal "non ha più il permesso: ricollega l'account", errore.message
    assert_not @capo.reload.google?
  end

  test "un guasto durante il rinnovo non scollega nessuno" do
    @capo.update!(google_scade_il: 1.minute.ago)
    GOOGLE.guasta("/token", 503)
    assert_raises(GoogleApi::Errore) { chiama }
    assert @capo.reload.google?
  end

  test "gli errori si capiscono" do
    { [ 403, "storageQuotaExceeded" ] => /spazio esaurito/, [ 403, "insufficientPermissions" ] => /non ha dato tutti i permessi/, [ 429, nil ] => /aspettare/, [ 500, nil ] => /errore \(500\)/ }.each do |(stato, motivo), messaggio|
      GOOGLE.guasta("/drive/", stato, motivo)
      assert_match messaggio, assert_raises(GoogleApi::Errore) { chiama }.message
    end
  end

  test "senza rete l'errore è uno solo, con un messaggio" do
    porta_chiusa = TCPServer.open("127.0.0.1", 0) { |server| server.addr[1] }
    errore = assert_raises(GoogleApi::Errore) { GoogleApi.new(@capo).get("http://127.0.0.1:#{porta_chiusa}/") }
    assert_equal "non risponde: riprova tra poco", errore.message
    assert_nil errore.stato
  end
end
