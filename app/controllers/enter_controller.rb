# Entrare in un condominio: con il codice, cercandolo oppure creandolo.
class EnterController < ApplicationController
  DISTANZE = [ 5, 20, 50, 100 ].freeze
  QUANTI = 30
  rate_limit to: 10, within: 10.minutes, only: :create, with: -> { redirect_to enter_path, alert: "Troppi codici sbagliati: riprova tra dieci minuti." }

  def index
    authorize! :create, Condominio
    @distanza = DISTANZE.include?(params[:distanza].to_i) ? params[:distanza].to_i : 20
    @condominios = trovati
    @gia_iscritto = current_user.condominos.pluck(:condominio_id).to_set
    @gia_richiesto = current_user.requests.pluck(:condominio_id).to_set
  end

  def create
    authorize! :create, Condominio
    condominio = Condominio.con_codice(params[:codice])
    return redirect_to enter_path, alert: "Codice sbagliato: controllalo con chi ti ha invitato." unless condominio

    condomino = condominio.condominos.build(user: current_user)
    return redirect_to condominio_path(condominio), notice: "Sei già iscritto a questo condominio." unless condomino.save

    problema = con_google("La tua cartella Drive non è stata creata") { Cartelle.new(condominio).accogli(condomino) if condominio.cartella? }
    redirect_to condominio_path(condominio), notice: "Benvenuto in #{condominio.nome}.", alert: problema
  end

  private
    def trovati
      if params[:latitudine].present? && params[:longitudine].present?
        punto = [ params[:latitudine].to_f.clamp(-90, 90), params[:longitudine].to_f.clamp(-180, 180) ]
        @km = Condominio.vicini(punto, @distanza, QUANTI)
        Condominio.where(id: @km.keys).sort_by { |condominio| @km[condominio.id] }
      elsif params[:comune].present?
        Condominio.nel_comune(params[:comune]).per_nome.limit(QUANTI).to_a
      end
    end
end
