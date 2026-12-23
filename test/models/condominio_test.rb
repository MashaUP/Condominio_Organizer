require "test_helper"

class CondominioTest < ActiveSupport::TestCase
  setup { @capo = crea_utente("Capo") }

  test "accetta gli indirizzi italiani con il numero civico" do
    [ "Via Tiburtina 214", "via dell'Orso 12", "Piazza S. Pietro 1/A", "Largo di Torre Argentina, 3", "Via 25 Aprile 7", "Viale Niccolò Machiavelli 12 bis", "Contrada Sant'Andrea 4" ].each do |indirizzo|
      assert Condominio.new(nome: "A", comune: "B", indirizzo:).valid?, indirizzo
    end
  end

  test "rifiuta un indirizzo senza via o senza numero" do
    [ "", "Tiburtina", "Via Tiburtina", "214", "214 Via Tiburtina", "<script> 3" ].each do |indirizzo|
      assert_not Condominio.new(nome: "A", comune: "B", indirizzo:).valid?, indirizzo
    end
  end

  test "chi lo crea ne è l'amministratore" do
    condominio = crea_condominio(@capo)
    assert @capo.amministra?(condominio)
  end

  test "il codice non cambia quando si modifica il condominio" do
    # Nella versione dell'esame cambiava a ogni salvataggio, e gli inviti già mandati smettevano di valere.
    condominio = crea_condominio(@capo)
    assert_no_changes(-> { condominio.reload.flat_code }) { condominio.update!(nome: "Palazzo Rossi") }
    assert_changes(-> { condominio.reload.flat_code }) { condominio.cambia_codice! }
  end

  test "il codice si trova anche scritto con maiuscole e spazi" do
    condominio = crea_condominio(@capo)
    assert_equal condominio, Condominio.con_codice(" #{condominio.flat_code.upcase.scan(/..../).join(" ")} ")
    assert_nil Condominio.con_codice("")
    assert_nil Condominio.con_codice(nil)
  end

  test "le coordinate si cercano solo quando cambia l'indirizzo" do
    condominio = crea_condominio(@capo)
    assert_equal [ 41.9, 12.5 ], [ condominio.latitude, condominio.longitude ]
    Geocoder::Lookup::Test.set_default_stub([ { "coordinates" => [ 45.4, 9.1 ] } ])
    condominio.update!(nome: "Altro nome")
    assert_equal 41.9, condominio.latitude
    condominio.update!(comune: "Milano")
    assert_equal 45.4, condominio.latitude
  end

  test "se il servizio degli indirizzi non risponde il condominio si crea lo stesso" do
    Geocoder::Lookup::Test.set_default_stub([])
    assert crea_condominio(@capo).persisted?
  end

  test "una foto troppo pesante o di un altro formato viene rifiutata" do
    condominio = crea_condominio(@capo)
    condominio.avatar.attach(io: StringIO.new("<svg xmlns='http://www.w3.org/2000/svg'/>"), filename: "x.png", content_type: "image/png")
    assert_not condominio.valid?
    assert_match(/JPEG, PNG/, condominio.errors.full_messages.to_sentence)
  end
end
