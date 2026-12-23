source "https://rubygems.org"

ruby ">= 3.3"

gem "rails", "~> 8.1.4"
gem "propshaft"                                  # fogli di stile, script e immagini, senza Node.js
gem "puma", ">= 6"
gem "sqlite3", ">= 2.1"
gem "tzinfo-data", platforms: %i[windows jruby]

gem "devise", "~> 5.0"                           # account e password
gem "omniauth-google-oauth2", "~> 1.2"           # accesso con Google
gem "omniauth-rails_csrf_protection", "~> 2.0"
gem "cancancan", "~> 3.6"                        # chi può fare che cosa
gem "geocoder", "~> 1.8"                         # coordinate degli indirizzi e distanze
gem "icalendar", "~> 2.10"                       # eventi allegati alle email
gem "image_processing", "~> 2.3"                 # foto ridotte
gem "ruby-vips", "~> 2.3", require: false         # usato da image_processing; serve la libreria libvips
gem "rails-i18n", "~> 8.1"

group :development, :test do
  gem "brakeman", require: false                 # controllo di sicurezza del codice
  gem "dotenv", "~> 3.1"                         # legge il file .env
end

group :test do
  gem "capybara"
  gem "cuprite", "~> 1.0"                        # le prove nel browser: comanda Chrome senza altri programmi
end
