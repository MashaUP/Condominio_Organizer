require "test_helper"

class BachecaTest < ActionDispatch::IntegrationTest
  setup do
    @capo, @anna, @bruno = crea_con_google("Capo"), crea_utente("Anna"), crea_utente("Bruno")
    @casa = crea_condominio(@capo, @anna, @bruno)
  end

  def pubblica(**altro) = post(condominio_posts_path(@casa), params: { post: { title: "Ascensore", body: "Fermo giovedì", **altro } })

  test "un avviso si pubblica, si commenta e si elimina con i suoi commenti" do
    sign_in @anna
    pubblica
    assert_avviso "Pubblicato in bacheca."
    assert_select ".foglio h3", text: "Ascensore"
    sign_in @bruno
    post post_comments_path(Post.last), params: { comment: { body: "Grazie" } }
    assert_avviso "Commento pubblicato."
    assert_select ".commento", text: /Grazie/
    sign_in @anna
    delete post_path(Post.last)
    assert_avviso "Avviso eliminato."
    assert_equal 0, Comment.count
  end

  test "chi fa parte del condominio trova il modulo per scrivere, aperto se la bacheca è vuota" do
    sign_in @anna
    get condominio_path(@casa)
    assert_select "details[open] form[action='#{condominio_posts_path(@casa)}']"
    pubblica
    follow_redirect!
    assert_select "details:not([open]) form[action='#{condominio_posts_path(@casa)}']"
  end

  test "se c'è un errore il testo scritto non si perde" do
    sign_in @anna
    pubblica(title: "A")
    assert_response :unprocessable_content
    assert_select "details[open] .avviso.male", text: /Titolo/
    assert_select "textarea", text: "Fermo giovedì"
    post post_comments_path(@casa.posts.create!(user: @anna, title: "Avviso", body: "Testo")), params: { comment: { body: "a" } }
    assert_response :unprocessable_content
    assert_select ".avviso.male", text: /Commento/
  end

  test "il testo degli utenti non diventa codice" do
    sign_in @anna
    pubblica(title: "<b>Ciao</b>", body: "<script>alert(1)</script> <a href='javascript:alert(1)'>qui</a>")
    follow_redirect!
    assert_select ".foglio script, .foglio b, .foglio p a", 0
    assert_select ".foglio p", text: /<script>alert\(1\)<\/script>/
  end

  test "gli avvisi vecchi si raggiungono una pagina alla volta" do
    ultimo = nil
    (Bacheca::QUANTI + 3).times { |i| ultimo = @casa.posts.create!(user: @anna, title: "Avviso #{i}", body: "Testo") }
    sign_in @anna
    get condominio_path(@casa)
    assert_select ".foglio", Bacheca::QUANTI
    assert_select ".foglio h3", text: ultimo.title
    get css_select("a:contains('Avvisi più vecchi')").first["href"]
    assert_equal [ "Avviso 2", "Avviso 1", "Avviso 0" ], css_select(".foglio h3").map(&:text)
    assert_select "a", text: "Avvisi più vecchi", count: 0
    assert_select "a", text: "Torna ai più recenti"
  end

  test "senza cartella Drive il modulo non chiede un file, e se arriva lo dice" do
    sign_in @anna
    get condominio_path(@casa)
    assert_select "input[type=file]", 0
    pubblica(file: fixture_file_upload("foto.jpg", "image/jpeg"))
    assert_avviso "Il file non è stato caricato: la cartella Drive non è attiva.", tipo: "male"
    assert_equal 1, Post.count
  end

  test "il file di un condomino va nella sua cartella, quello dell'amministratore a chi sceglie" do
    Cartelle.new(@casa).crea(@capo)
    sign_in @anna
    pubblica(file: fixture_file_upload("foto.jpg", "image/jpeg"))
    assert_avviso "Pubblicato in bacheca. Il file è nella cartella Drive."
    caricato = GOOGLE.file.values.last
    assert_equal [ "foto.jpg", [ iscrizione(@anna, @casa).folder_id ] ], caricato.values_at("name", "parents")
    assert_equal file_fixture("foto.jpg").binread, caricato["contenuto"].b, "il file arriva intero"

    sign_in @capo
    pubblica(file: fixture_file_upload("foto.jpg", "image/jpeg"), condomino_ids: [ iscrizione(@bruno, @casa).id ])
    assert_equal [ iscrizione(@bruno, @casa).folder_id ], GOOGLE.file.values.last["parents"]
    pubblica(file: fixture_file_upload("foto.jpg", "image/jpeg"))
    assert_avviso "Il file non è stato caricato: scegli a chi mandarlo.", tipo: "male"
  end

  test "se Google non risponde l'avviso resta e si dice che il file manca" do
    Cartelle.new(@casa).crea(@capo)
    sign_in @anna
    GOOGLE.guasta("/upload/", 503)
    pubblica(file: fixture_file_upload("foto.jpg", "image/jpeg"))
    assert_avviso "Il file non è stato caricato: Google ha risposto con un errore (503).", tipo: "male"
    assert_equal 1, Post.count
  end
end
