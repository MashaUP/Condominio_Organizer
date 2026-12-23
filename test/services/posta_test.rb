require "test_helper"

class PostaDaGmailTest < ActiveSupport::TestCase
  setup do
    @capo, @anna = crea_con_google("Capo"), crea_utente("Anna")
    @casa = crea_condominio(@capo, @anna)
  end

  test "chi ha collegato Google scrive dal suo Gmail, con i destinatari in copia nascosta" do
    Posta.invia(CondominioMailer.ai_condomini(@casa, @capo, "Perché l'acqua è chiusa", [ "anna@example.com" ]), da: @capo)
    assert_empty ActionMailer::Base.deliveries
    email = GOOGLE.email.sole
    assert_equal [ "Capo <capo@gmail.com>", [ "anna@example.com" ] ], [ email[:from].decoded, email.bcc ]
    assert_includes email.body.decoded.force_encoding("UTF-8"), "Perché l'acqua è chiusa"
  end

  test "chi non l'ha collegato scrive dalla casella del sito" do
    Posta.invia(CondominioMailer.invito(@casa, @anna, "nuova@example.com"), da: @anna)
    assert_empty GOOGLE.email
    assert_equal [ "servizio@example.com" ], ActionMailer::Base.deliveries.sole.from
  end

  test "un errore di Gmail si legge" do
    GOOGLE.guasta("/gmail/", 429)
    errore = assert_raises(Posta::Errore) { Posta.invia(CondominioMailer.invito(@casa, @capo, "nuova@example.com"), da: @capo) }
    assert_equal "Email non inviata: Google chiede di aspettare: riprova tra qualche minuto.", errore.message
  end
end
