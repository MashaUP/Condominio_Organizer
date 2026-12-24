require "application_system_test_case"

class TelefonoTest < ApplicationSystemTestCase
  LUNGO = "Supercalifragilistichespiralidosissimevolmente".freeze

  # Nomi e testi lunghissimi: niente deve uscire dallo schermo, né sul telefono né sul computer.
  test "nessuna pagina sborda, anche con parole lunghissime" do
    capo = crea_utente(LUNGO.first(40), email: "#{"a" * 60}@example.com", is_admin: false)
    anna = crea_utente("Anna #{LUNGO.first(34)}")
    casa = crea_condominio(capo, anna, nome: LUNGO, comune: LUNGO, indirizzo: "Via #{LUNGO} 12")
    casa.requests.create!(user: crea_utente("Bruno #{LUNGO.first(33)}"))
    avviso = casa.posts.create!(user: anna, title: LUNGO, body: "#{LUNGO * 3} https://example.com/#{"x" * 200}")
    avviso.comments.create!(user: capo, body: LUNGO * 4)
    evento = casa.events.create!(user: capo, categoria: "assemblea", titolo: LUNGO, start_time: 1.day.from_now)
    staff = crea_utente("Staff", is_admin: true)

    # 280 è più stretto di quasi tutti i telefoni: lascia margine ai caratteri larghi, diversi da un computer all'altro.
    @sbordano = []
    [ 280, 320, 375, 768, 1200 ].each do |larghezza|
      Capybara.reset_sessions!
      page.current_window.resize_to(larghezza, 800)
      controlla root_path, new_user_session_path, new_user_registration_path, new_contact_path
      accedi capo
      controlla condominios_path, condominio_path(casa), edit_condominio_path(casa), condominio_condominos_path(casa), new_condominio_comunicazione_path(casa), new_condominio_invito_path(casa),
        condominio_events_path(casa), condominio_event_path(casa, evento), new_condominio_event_path(casa), post_path(avviso), enter_path(comune: LUNGO), requests_path, edit_user_registration_path, stato_path
      Capybara.reset_sessions!
      accedi staff
      controlla admin_path, condominios_path, new_admin_comunicazione_path
    end
    assert_empty @sbordano
  end

  def controlla(*pagine)
    pagine.each do |pagina|
      visit pagina
      assert_selector "h1"
      @sbordano << "#{pagina} a #{page.evaluate_script("innerWidth")} px" if sborda?
    end
  end
end
