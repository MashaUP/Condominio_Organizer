require "test_helper"

# Chi può fare che cosa, provato chiamando gli indirizzi: nascondere un pulsante non basta.
class PermessiTest < ActionDispatch::IntegrationTest
  RUOLI = %i[nessuno estraneo condomino amministratore staff].freeze

  setup do
    @estraneo, @amministratore, @condomino, @vicino, @in_attesa = %w[Estraneo Amministratore Condomino Vicino Attesa].map { |nome| crea_utente(nome) }
    @staff = crea_utente("Staff", is_admin: true)
    @casa = crea_condominio(@amministratore, @condomino, @vicino)
    # L'estraneo amministra un altro condominio: deve restare fuori da questo.
    @altra = crea_condominio(@estraneo, nome: "Altra casa")
    @avviso = @casa.posts.create!(user: @vicino, title: "Avviso", body: "Testo dell'avviso")
    @commento = @avviso.comments.create!(user: @vicino, body: "Un commento")
    @evento = @casa.events.create!(user: @amministratore, categoria: "assemblea", titolo: "Assemblea", start_time: 3.days.from_now)
    @richiesta = @casa.requests.create!(user: @in_attesa)
  end

  # Prova la stessa chiamata con ogni ruolo. Ciò che cambia viene annullato tra un ruolo e l'altro.
  def solo(*permessi, metodo, percorso, **opzioni)
    RUOLI.each do |ruolo|
      ActiveRecord::Base.transaction(requires_new: true) do
        reset!
        Rails.cache.clear
        sign_in instance_variable_get("@#{ruolo}") unless ruolo == :nessuno
        send(metodo, percorso, **opzioni)
        assert_equal permessi.include?(ruolo), !negato?, "#{ruolo}: #{metodo} #{percorso} → #{response.status} #{flash[:alert]}"
        assert_operator response.status, :<, 400, "#{ruolo}: #{metodo} #{percorso}"
        raise ActiveRecord::Rollback
      end
    end
  end

  def negato? = response.redirect? && [ "Non hai il permesso di farlo.", "Quello che cerchi non c'è più.", "Accedi o iscriviti per continuare." ].include?(flash[:alert])

  test "le pagine del condominio le vede solo chi ne fa parte" do
    [ condominio_path(@casa), condominio_condominos_path(@casa), condominio_events_path(@casa), condominio_event_path(@casa, @evento), post_path(@avviso) ].each do |pagina|
      solo :condomino, :amministratore, :staff, :get, pagina
    end
  end

  test "modificare, eliminare e cambiare il codice spetta a chi amministra" do
    solo :amministratore, :staff, :get, edit_condominio_path(@casa)
    solo :amministratore, :staff, :patch, condominio_path(@casa), params: { condominio: { nome: "Nuovo" } }
    solo :amministratore, :staff, :patch, codice_condominio_path(@casa)
    solo :amministratore, :staff, :delete, condominio_path(@casa)
    solo :amministratore, :post, cartella_condominio_path(@casa)
  end

  test "inviti e messaggi" do
    solo :amministratore, :staff, :get, new_condominio_invito_path(@casa)
    solo :amministratore, :staff, :post, condominio_invito_path(@casa), params: { email: "nuovo@example.com" }
    solo :amministratore, :get, new_condominio_comunicazione_path(@casa)
    solo :amministratore, :post, condominio_comunicazione_path(@casa), params: { comunicazione: { testo: "Ciao", destinatari: [ iscrizione(@vicino, @casa).id ] } }
  end

  test "la bacheca" do
    solo :condomino, :amministratore, :staff, :post, condominio_posts_path(@casa), params: { post: { title: "Titolo", body: "Testo" } }
    solo :condomino, :amministratore, :staff, :post, post_comments_path(@avviso), params: { comment: { body: "Anch'io" } }
    # Avviso e commento sono di un altro condomino.
    solo :amministratore, :staff, :delete, post_path(@avviso)
    solo :amministratore, :staff, :delete, post_comment_path(@avviso, @commento)
  end

  test "ognuno elimina i propri avvisi e commenti" do
    sign_in @vicino
    assert_difference("Comment.count", -1) { delete post_comment_path(@avviso, @commento) }
    assert_difference("Post.count", -1) { delete post_path(@avviso) }
  end

  test "gli eventi" do
    dati = { event: { categoria: "assemblea", titolo: "Nuova", start_time: "2027-03-01T18:00" } }
    solo :amministratore, :staff, :get, new_condominio_event_path(@casa)
    solo :amministratore, :staff, :post, condominio_events_path(@casa), params: dati
    solo :amministratore, :staff, :get, edit_condominio_event_path(@casa, @evento)
    solo :amministratore, :staff, :patch, condominio_event_path(@casa, @evento), params: dati
    solo :amministratore, :staff, :delete, condominio_event_path(@casa, @evento)
  end

  test "le persone e i ruoli" do
    vicino, capo = iscrizione(@vicino, @casa), iscrizione(@amministratore, @casa)
    solo :amministratore, :staff, :delete, condominio_condomino_path(@casa, vicino)
    solo :amministratore, :staff, :patch, eleva_condominio_condomino_path(@casa, vicino)
    solo :amministratore, :staff, :patch, cedi_condominio_condomino_path(@casa, capo), params: { erede_id: vicino.id }
  end

  test "un amministratore non può togliere il ruolo a un altro amministratore, né farlo uscire" do
    secondo = iscrizione(@vicino, @casa).tap { |condomino| condomino.update!(is_condo_admin: true) }
    solo :staff, :patch, cedi_condominio_condomino_path(@casa, secondo)
    solo :staff, :delete, condominio_condomino_path(@casa, secondo)
  end

  test "una richiesta la accetta chi amministra; la annulla anche chi l'ha fatta" do
    solo :amministratore, :staff, :patch, accetta_request_path(@richiesta)
    solo :amministratore, :staff, :delete, request_path(@richiesta)
    sign_in @in_attesa
    patch accetta_request_path(@richiesta)
    assert negato?, "chi chiede di entrare non può accettarsi da solo"
    assert_difference("Request.count", -1) { delete request_path(@richiesta) }
  end

  test "il pannello è solo dello staff" do
    solo :staff, :get, admin_path
    solo :staff, :get, new_admin_comunicazione_path
    solo :staff, :post, admin_comunicazione_path, params: { comunicazione: { testo: "Ciao", destinatari: [ @amministratore.id ] } }
    solo :staff, :patch, eleva_admin_utente_path(@vicino)
    solo :staff, :delete, admin_utente_path(@vicino)
  end

  test "lo staff non si elimina a vicenda" do
    altro = crea_utente("Altro staff", is_admin: true)
    sign_in @staff
    assert_no_difference("User.count") { delete admin_utente_path(altro) }
  end

  test "un elemento di un altro condominio non passa da un indirizzo che gli appartiene" do
    altro_evento = @altra.events.create!(user: @estraneo, categoria: "generico", titolo: "Altrove", start_time: 1.day.from_now)
    altro_avviso = @altra.posts.create!(user: @estraneo, title: "Altrove", body: "Testo")
    altro_commento = altro_avviso.comments.create!(user: @estraneo, body: "Altrove")
    sign_in @amministratore
    get condominio_event_path(@casa, altro_evento)
    assert negato?
    delete condominio_event_path(@casa, altro_evento)
    assert negato?
    delete condominio_condomino_path(@casa, iscrizione(@estraneo, @altra))
    assert negato?
    delete post_comment_path(@avviso, altro_commento)
    assert negato?
    assert Event.exists?(altro_evento.id) && Comment.exists?(altro_commento.id) && @estraneo.amministra?(@altra)
  end

  test "dai moduli non passano campi che non ci sono" do
    sign_in @condomino
    post condominio_posts_path(@casa), params: { post: { title: "Titolo", body: "Testo", user_id: @vicino.id, condominio_id: @altra.id } }
    assert_equal [ @condomino, @casa ], [ Post.last.user, Post.last.condominio ]
    put user_registration_path, params: { user: { uname: "Io", is_admin: true, google_uid: "x", from_oauth: true } }
    assert_equal [ "Io", false, nil, false ], @condomino.reload.values_at(:uname, :is_admin, :google_uid, :from_oauth)
  end

  test "chi viene tolto dal condominio non resta in un giro di reindirizzamenti" do
    sign_in @condomino
    get condominio_path(@casa)
    iscrizione(@condomino, @casa).destroy!
    pagina = condominio_url(@casa)
    get condominio_path(@casa, mese: "2027-01"), headers: { "Referer" => pagina }
    assert_redirected_to root_path
    post condominio_posts_path(@casa), params: { post: { title: "Titolo", body: "Testo" } }, headers: { "Referer" => pagina }
    assert_redirected_to pagina
    get pagina, headers: { "Referer" => pagina }
    assert_redirected_to root_path
    assert_avviso "Non hai il permesso di farlo.", tipo: "male"
  end
end
