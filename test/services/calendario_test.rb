require "test_helper"

class CalendarioTest < ActiveSupport::TestCase
  setup do
    @capo, @anna = crea_con_google("Capo"), crea_utente("Anna")
    @casa = crea_condominio(@capo, @anna)
    @evento = @casa.events.create!(user: @capo, categoria: "assemblea", titolo: "Assemblea", start_time: Time.zone.local(2027, 7, 1, 18, 30))
  end

  test "scrivere due volte aggiorna, non raddoppia" do
    2.times { Calendario.new(@evento).scrivi }
    assert_equal 1, GOOGLE.eventi.size
    assert_equal "2027-07-01T18:30:00+02:00", GOOGLE.eventi.values.sole.dig("start", "dateTime")
    assert_equal [ { "method" => "email", "minutes" => 1440 } ], GOOGLE.eventi.values.sole.dig("reminders", "overrides")
  end

  test "se l'evento è stato cancellato da Google, si ricrea" do
    Calendario.new(@evento).scrivi
    GOOGLE.eventi.clear
    Calendario.new(@evento).scrivi
    assert_equal [ @evento.reload.calendar_id ], GOOGLE.eventi.keys
  end

  test "cancellare un evento che su Google non c'è più non è un errore" do
    Calendario.new(@evento).scrivi
    GOOGLE.eventi.clear
    assert_nothing_raised { Calendario.new(@evento).cancella }
  end
end
