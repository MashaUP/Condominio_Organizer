require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "il nome è obbligatorio, l'email è una e valida" do
    assert_not User.new(email: "a@example.com", password: PASSWORD).valid?
    crea_utente("Anna")
    assert_not User.new(uname: "Altra", email: "ANNA@example.com", password: PASSWORD).valid?
    assert_not User.new(uname: "Altra", email: "non valida", password: PASSWORD).valid?
  end

  test "un account Google non si apre con una password qualsiasi" do
    # Era il difetto più grave della versione dell'esame.
    utente = User.da_google(auth_google)
    assert utente.persisted?
    assert_not utente.valid_password?("qualsiasi")
    assert_not utente.valid_password?("")
  end

  test "chi torna con Google ritrova lo stesso account, anche se ha cambiato nome" do
    utente = User.da_google(auth_google)
    assert_equal utente, User.da_google(auth_google(nome: "Nome Nuovo", email: "altra@gmail.com"))
    assert_equal "nuovo@gmail.com", utente.reload.email
  end

  test "Google non apre un account con password che ha lo stesso indirizzo" do
    anna = crea_utente("Anna", email: "anna@gmail.com")
    utente = User.da_google(auth_google(email: "anna@gmail.com"))
    assert_not utente.persisted?
    assert_nil anna.reload.google_uid
  end

  test "i permessi di Google nel database sono cifrati" do
    utente = User.da_google(auth_google)
    riga = User.connection.select_one("SELECT google_token, google_refresh_token FROM users WHERE id = #{utente.id}")
    assert_not_includes riga.values.join, "buono-nuovo"
    assert_not_includes riga.values.join, "rinnovo-nuovo"
    assert_equal "rinnovo-nuovo", utente.reload.google_refresh_token
  end

  test "se SECRET_KEY_BASE è cambiata Google risulta scollegato, e si può ricollegare" do
    anna = crea_con_google("Anna")
    # Cifrati con un'altra chiave: non si leggono più.
    altra_chiave = ActiveRecord::Encryption::Encryptor.new.encrypt("rinnovo", key_provider: ActiveRecord::Encryption::DerivedSecretKeyProvider.new("un'altra chiave"))
    User.connection.execute("UPDATE users SET google_token = #{User.connection.quote(altra_chiave)}, google_refresh_token = #{User.connection.quote(altra_chiave)} WHERE id = #{anna.id}")

    anna = User.find(anna.id)
    assert_not anna.google?
    anna.update!(uname: "Anna B.")
    anna.collega_google(auth_google(uid: "uid-anna"))
    assert User.find(anna.id).google?
    User.connection.execute("UPDATE users SET google_refresh_token = #{User.connection.quote(altra_chiave)} WHERE id = #{anna.id}")
    User.find(anna.id).scollega_google
    assert_nil User.find(anna.id).google_refresh_token
  end

  test "se Google non rimanda il token di rinnovo si tiene quello di prima" do
    User.da_google(auth_google)
    assert_equal "rinnovo-nuovo", User.da_google(auth_google(rinnovo: nil)).google_refresh_token
  end

  test "scollegando Google un account nato con Google può comunque rientrare" do
    nato_con_google = User.da_google(auth_google)
    nato_con_google.scollega_google
    assert_equal nato_con_google, User.da_google(auth_google)
    anna = crea_con_google("Anna")
    anna.scollega_google
    assert_nil anna.google_uid
    assert_not anna.google?
  end
end
