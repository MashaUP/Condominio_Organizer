# Chi può fare che cosa. Ogni regola passa dall'iscrizione al condominio: senza, non si vede e non si tocca niente.
class Ability
  include CanCan::Ability

  def initialize(utente)
    return unless utente
    return staff(utente) if utente.is_admin?

    iscritto = { condominos: { user_id: utente.id } }
    amministra = { condominos: { user_id: utente.id, is_condo_admin: true } }

    can :create, Condominio
    can :read, Condominio, iscritto
    can %i[update destroy codice cartella scrivi], Condominio, amministra

    can %i[read create], Post, condominio: iscritto
    can :destroy, Post, user_id: utente.id
    can :destroy, Post, condominio: amministra

    can %i[read create], Comment, post: { condominio: iscritto }
    can :destroy, Comment, user_id: utente.id
    can :destroy, Comment, post: { condominio: amministra }

    can :read, Event, condominio: iscritto
    can %i[create update destroy], Event, condominio: amministra

    can %i[read create destroy], Request, user_id: utente.id
    can %i[read accetta destroy], Request, condominio: amministra

    can :read, Condomino, condominio: iscritto
    can :destroy, Condomino, user_id: utente.id
    # Un amministratore gestisce i condomini, non gli altri amministratori; il proprio ruolo lo può cedere.
    can %i[destroy eleva], Condomino, is_condo_admin: false, condominio: amministra
    can :cedi, Condomino, user_id: utente.id, is_condo_admin: true
  end

  private
    # Lo staff del sito modera tutto, ma non entra nei condomini come condomino.
    def staff(utente)
      can %i[read update destroy codice], Condominio
      can %i[read create destroy], [ Post, Comment ]
      can %i[read create update destroy], Event
      can %i[read accetta destroy], Request
      can %i[read destroy eleva cedi], Condomino
      can :read, User
      can %i[destroy eleva], User, is_admin: false
      can :gestisci, :sito
    end
end
