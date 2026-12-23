require "test_helper"
require "capybara/cuprite"

# Le prove nel browser: Chrome o Chromium senza finestra. Se non lo trova da solo, l'eseguibile si indica con BROWSER_PATH.
# Un errore di JavaScript in una pagina fa fallire la prova.
class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :cuprite, screen_size: [ 1200, 900 ], options: { js_errors: true, process_timeout: 30, timeout: 15, dockerize: Process.uid.zero? }
  Capybara.enable_aria_label = true

  def accedi(utente)
    visit new_user_session_path
    fill_in "Email", with: utente.email
    fill_in "Password", with: PASSWORD
    within("main") { click_on "Accedi" }
    assert_text "Bentornato."
  end

  # Un'altra persona, con il suo browser.
  def dal_browser_di(utente, &)
    using_session(utente.email) do
      accedi(utente)
      instance_exec(&)
    end
  end

  def comando(nome, **parametri) = page.driver.current_page.command(nome, **parametri)
  def permetti(*permessi) = comando("Browser.grantPermissions", permissions: permessi, browserContextId: page.driver.current_page.context_id)
  def sborda? = page.evaluate_script("document.documentElement.scrollWidth > innerWidth")
end
