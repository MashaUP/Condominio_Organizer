require "test_helper"

class CartelleTest < ActiveSupport::TestCase
  setup do
    @capo, @anna, @bruno = crea_con_google("Capo"), crea_utente("Anna"), crea_utente("Bruno")
    @casa = crea_condominio(@capo, @anna, @bruno)
  end

  def cartelle = Cartelle.new(@casa)
  def chi_vede(cartella) = GOOGLE.permessi[cartella].values.sort
  def sottocartelle = GOOGLE.file.values.select { |file| file["parents"] == [ @casa.folder_id ] }.map { |file| file["name"] }.sort

  test "ogni condomino ha una cartella che vedono solo lui e gli amministratori" do
    cartelle.crea(@capo)
    assert @casa.reload.cartella?
    assert_equal "CondominioOrganizer - Palazzo Verdi", GOOGLE.file[@casa.folder_id]["name"]
    assert_equal %w[Anna Bruno], sottocartelle
    assert_equal [ "anna@example.com" ], chi_vede(iscrizione(@anna, @casa).folder_id)
    assert_empty chi_vede(@casa.folder_id), "la cartella intera è di chi l'ha creata: nessun altro permesso"
    assert_empty @casa.senza_cartella
  end

  test "chi diventa amministratore vede tutto, chi smette torna alla sua cartella" do
    cartelle.crea(@capo)
    anna = iscrizione(@anna, @casa)
    anna.update!(is_condo_admin: true)
    cartelle.aggiorna(anna)
    assert_equal [ "anna@example.com" ], chi_vede(@casa.folder_id)

    anna.update!(is_condo_admin: false)
    cartelle.aggiorna(anna)
    assert_empty chi_vede(@casa.folder_id)
    assert_equal [ "anna@example.com" ], chi_vede(anna.reload.folder_id)
  end

  test "chi esce non vede più niente, ma i documenti restano" do
    cartelle.crea(@capo)
    anna = iscrizione(@anna, @casa)
    cartelle.saluta(anna)
    assert_empty chi_vede(anna.folder_id)
    assert GOOGLE.file.key?(anna.folder_id)
  end

  test "un amministratore che esce perde sia la cartella intera sia la sua" do
    cartelle.crea(@capo)
    anna = iscrizione(@anna, @casa)
    anna.update!(is_condo_admin: true)
    cartelle.aggiorna(anna)
    cartelle.saluta(anna)
    assert_empty chi_vede(@casa.folder_id) + chi_vede(anna.folder_id)
  end

  test "se Google si ferma a metà si può completare senza doppioni" do
    GOOGLE.guasta("/permissions", 503)
    assert_raises(GoogleApi::Errore) { cartelle.crea(@capo) }
    assert_equal 2, @casa.reload.senza_cartella.count
    cartelle.completa
    assert_empty @casa.senza_cartella
    assert_equal %w[Anna Bruno], sottocartelle
    assert_equal [ [ "anna@example.com" ], [ "bruno@example.com" ] ], [ @anna, @bruno ].map { |utente| chi_vede(iscrizione(utente, @casa).folder_id) }
  end

  test "la cartella non si usa più se chi l'ha creata non amministra o ha scollegato Google" do
    cartelle.crea(@capo)
    iscrizione(@anna, @casa).update!(is_condo_admin: true)
    iscrizione(@capo, @casa).update!(is_condo_admin: false)
    assert_not @casa.reload.cartella?
    iscrizione(@capo, @casa).update!(is_condo_admin: true)
    assert @casa.reload.cartella?
    @capo.scollega_google
    assert_not @casa.reload.cartella?
  end

  test "un nuovo amministratore può ripartire con una cartella sua" do
    cartelle.crea(@capo)
    vecchia = @casa.folder_id
    dora = crea_con_google("Dora")
    @casa.condominos.create!(user: dora, is_condo_admin: true)
    iscrizione(@capo, @casa).update!(is_condo_admin: false)
    Cartelle.new(@casa.reload).crea(dora)
    assert_not_equal vecchia, @casa.folder_id
    assert_equal %w[Anna Bruno Capo], sottocartelle
  end

  test "eliminando il condominio la cartella finisce nel cestino" do
    cartelle.crea(@capo)
    cartelle.cestina
    assert GOOGLE.file[@casa.folder_id]["trashed"]
  end
end
