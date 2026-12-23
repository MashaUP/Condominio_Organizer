namespace :staff do
  desc "Nomina nello staff del sito chi ha questo indirizzo: ruby bin/rails staff:nomina EMAIL=nome@example.com"
  task nomina: :environment do
    utente = User.find_by(email: ENV["EMAIL"].to_s.strip.downcase)
    abort "Nessun account con questo indirizzo: prima iscriviti dal sito." unless utente
    utente.update!(is_admin: true)
    puts "#{utente.uname} fa parte dello staff."
  end
end
