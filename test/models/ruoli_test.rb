require "test_helper"

class RuoliTest < ActiveSupport::TestCase
  setup do
    @capo, @anna, @bruno = %w[Capo Anna Bruno].map { |nome| crea_utente(nome) }
    @condominio = crea_condominio(@capo, @anna, @bruno)
  end

  test "se l'unico amministratore se ne va, il ruolo passa a chi è iscritto da più tempo" do
    iscrizione(@capo, @condominio).destroy!
    assert @anna.amministra?(@condominio)
    assert_not @bruno.amministra?(@condominio)
  end

  test "se resta un altro amministratore, nessuno cambia ruolo" do
    iscrizione(@bruno, @condominio).update!(is_condo_admin: true)
    iscrizione(@capo, @condominio).destroy!
    assert_equal [ @bruno ], @condominio.amministratori.map(&:user)
  end

  test "quando esce l'ultima persona il condominio viene eliminato" do
    @condominio.posts.create!(user: @capo, title: "Avviso", body: "Testo")
    @condominio.condominos.order(:id).to_a.each(&:destroy!)
    assert_not Condominio.exists?(@condominio.id)
    assert_equal 0, Post.count
  end

  test "un account si elimina anche con avvisi, commenti, eventi e richieste" do
    # Nella versione dell'esame i commenti bloccavano la cancellazione.
    avviso = @condominio.posts.create!(user: @capo, title: "Avviso", body: "Testo")
    avviso.comments.create!(user: @anna, body: "Risposta")
    @condominio.posts.create!(user: @anna, title: "Altro", body: "Testo").comments.create!(user: @capo, body: "Risposta")
    evento = @condominio.events.create!(user: @capo, categoria: "assemblea", titolo: "Assemblea", start_time: 1.day.from_now)
    crea_condominio(crea_utente("Dora"), nome: "Altro").requests.create!(user: @capo)

    @capo.destroy!
    assert_equal [ "Altro" ], @condominio.posts.pluck(:title)
    assert_equal 0, Comment.count
    assert_equal 0, Request.count
    assert_nil evento.reload.user, "l'evento resta al condominio"
    assert @anna.amministra?(@condominio)
  end

  test "eliminando il condominio spariscono anche iscrizioni e richieste, non le persone" do
    @condominio.requests.create!(user: crea_utente("Dora"))
    assert_no_difference("User.count") { @condominio.destroy! }
    assert_equal 0, Condomino.count
    assert_equal 0, Request.count
  end

  test "una richiesta accettata si chiude, e non se ne può fare una seconda" do
    dora = crea_utente("Dora")
    richiesta = @condominio.requests.create!(user: dora)
    assert_not @condominio.requests.build(user: dora).valid?
    richiesta.accetta!
    assert_not Request.exists?(richiesta.id)
    assert_not @condominio.requests.build(user: dora).valid?, "è già iscritta"
  end
end
