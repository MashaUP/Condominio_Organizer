# Versione, «Cerca aggiornamento» e report da copiare in una segnalazione.
class StatoController < ApplicationController
  skip_authorization_check

  def show
    @report = report
  end

  def create
    @aggiornamento = Progetto.cerca_aggiornamento
    @report = report
    render :show
  end

  private
    # Solo stati e conteggi: mai nomi, indirizzi, codici o chiavi.
    def report
      [
        "CondominioOrganizer #{Progetto::VERSIONE}",
        "Rails #{Rails.version}, Ruby #{RUBY_VERSION}, #{Rails.env}",
        "Database: #{ActiveRecord::Base.connection_db_config.adapter}, tabelle #{ActiveRecord::Base.connection_pool.migration_context.needs_migration? ? "da aggiornare" : "aggiornate"}",
        "Google: #{GoogleApi.attiva? ? "chiavi presenti" : "chiavi mancanti"}, #{current_user.google? ? "collegato" : "non collegato"}",
        "Posta del sito: #{Posta.pronta? ? "attiva" : "spenta"}",
        "Ruolo: #{current_user.is_admin? ? "staff" : "utente"}, condomini #{current_user.condominos.count}, da amministratore #{current_user.condominos.where(is_condo_admin: true).count}"
      ].join("\n")
    end
end
