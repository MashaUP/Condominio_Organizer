# Coordinate degli indirizzi da OpenStreetMap (Nominatim), che chiede di dichiarare chi chiama.
# Se non risponde si va avanti senza coordinate: il condominio si trova comunque per città.
Geocoder.configure(
  lookup: Rails.env.test? ? :test : :nominatim,
  language: :it,
  units: :km,
  timeout: 5,
  http_headers: { "User-Agent" => "CondominioOrganizer/#{Progetto::VERSIONE} (#{Rails.configuration.x.indirizzo})" }
)
