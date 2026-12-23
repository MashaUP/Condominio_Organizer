ENV["RAILS_ENV"] ||= "test"
require_relative "finti/google"

# Google e GitHub finti: gli indirizzi vanno decisi prima di caricare l'applicazione.
GOOGLE = GoogleFinto.new
ENV.update(
  "APP_URL" => "http://www.example.com", "GOOGLE_API_ID" => "id-di-prova", "GOOGLE_API_SECRET" => "chiave-di-prova",
  "GOOGLE_TOKEN_URL" => "#{GOOGLE.base}/token", "GOOGLE_API_URL" => GOOGLE.base, "GMAIL_API_URL" => GOOGLE.base,
  "EMAIL_DI_SERVIZIO" => "servizio@example.com", "UPDATE_URL" => "#{GOOGLE.base}/github"
)
require_relative "../config/environment"
require "rails/test_help"
require "capybara/rails"

GOOGLE.avvia
OmniAuth.config.test_mode = true

module Aiuti
  PASSWORD = "una-password-di-prova"

  def crea_utente(nome, **altro)
    User.create!(uname: nome, email: "#{nome.parameterize}@example.com", password: PASSWORD, **altro)
  end

  # Un utente con Google collegato e il permesso valido per un'ora.
  def crea_con_google(nome, **altro)
    crea_utente(nome, email: "#{nome.parameterize}@gmail.com", google_uid: "uid-#{nome.parameterize}", google_token: "buono", google_refresh_token: "rinnovo", google_scade_il: 1.hour.from_now, **altro)
  end

  def crea_condominio(amministratore, *condomini, **dati)
    condominio = Condominio.apri({ nome: "Palazzo Verdi", comune: "Roma", indirizzo: "Via Verdi 12" }.merge(dati), amministratore)
    raise condominio.errors.full_messages.to_sentence unless condominio.persisted?
    condomini.each { |utente| condominio.condominos.create!(user: utente) }
    condominio
  end

  def iscrizione(utente, condominio) = condominio.condominos.find_by!(user: utente)

  def auth_google(uid: "uid-nuovo", email: "nuovo@gmail.com", nome: "Persona Nuova", rinnovo: "rinnovo-nuovo")
    OmniAuth::AuthHash.new(provider: "google_oauth2", uid:, info: { email:, name: nome },
      credentials: { token: "buono-nuovo", refresh_token: rinnovo, expires_at: 1.hour.from_now.to_i })
  end
end

class ActiveSupport::TestCase
  include Aiuti

  setup do
    GOOGLE.azzera
    Rails.cache.clear
    ActionMailer::Base.deliveries.clear
    Geocoder::Lookup::Test.reset
    Geocoder::Lookup::Test.set_default_stub([ { "coordinates" => [ 41.9, 12.5 ] } ])
  end
end

class ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  # Segue i reindirizzamenti e controlla l'avviso mostrato.
  def assert_avviso(testo, tipo: "bene")
    follow_redirect! while response.redirect?
    assert_select ".avviso.#{tipo}", text: testo
  end
end
