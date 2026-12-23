# Un condominio di prova, solo per lo sviluppo: ruby bin/rails db:seed
# Si entra come amministratore con interno1@example.com, come staff con staff@example.com. Password per tutti: condominio
if Rails.env.production?
  puts "I dati di prova non si creano in produzione."
  return
end

Geocoder.configure(lookup: :test)
Geocoder::Lookup::Test.set_default_stub([ { "coordinates" => [ 41.9028, 12.5134 ] } ])

persona = ->(nome, **altro) do
  User.create_with(uname: nome, password: "condominio", **altro).find_or_create_by!(email: "#{nome.downcase.delete(" ")}@example.com")
end

persona.("Staff", is_admin: true)
interni = (1..7).map { |numero| persona.("Interno #{numero}") }

condominio = Condominio.find_by(nome: "Condominio Tiburtina") ||
  Condominio.apri({ nome: "Condominio Tiburtina", comune: "Roma", indirizzo: "Via Tiburtina 214" }, interni.first)
interni[1..5].each { |utente| condominio.condominos.find_or_create_by!(user: utente) }
Request.find_or_create_by!(condominio:, user: interni.last) unless condominio.users.include?(interni.last)

if condominio.posts.none?
  ascensore = condominio.posts.create!(user: interni[0], title: "Ascensore fermo giovedì", body: "Giovedì mattina passa la manutenzione: dalle 9 alle 12 l'ascensore resta fermo.\n\nChi ha bisogno di aiuto con la spesa può suonare all'interno 1.")
  ascensore.comments.create!(user: interni[2], body: "Grazie dell'avviso. Io sono in casa tutta la mattina, se serve una mano.")
  ascensore.comments.create!(user: interni[4], body: "Si sa se il pomeriggio funziona di nuovo?")
  condominio.posts.create!(user: interni[3], title: "Bicicletta in cortile", body: "C'è una bicicletta blu legata alla ringhiera da più di un mese. Di chi è?")
end

if condominio.events.none?
  condominio.events.create!(user: interni[0], categoria: "assemblea", titolo: "Assemblea ordinaria", start_time: 6.days.from_now.change(hour: 18, min: 30))
  condominio.events.create!(user: interni[0], categoria: "pagamento", titolo: "Seconda rata", start_time: 20.days.from_now.change(hour: 12))
end

puts "Pronto: accedi con interno1@example.com e la password «condominio»."
