module ApplicationHelper
  def titolo(testo) = content_for(:titolo, testo)

  def conta(numero, uno, tanti) = "#{number_with_delimiter(numero)} #{numero == 1 ? uno : tanti}"

  # La foto della persona oppure le iniziali: «Interno 4» diventa «I4».
  def foto(utente)
    if utente.avatar.attached? && utente.avatar.variable?
      image_tag utente.avatar.variant(:piccola), alt: "", width: 48, height: 48, class: "foto", loading: "lazy"
    else
      tag.span(utente.uname.split.first(2).map(&:first).join.upcase, class: "foto", aria: { hidden: true })
    end
  end

  # Un pulsante che cambia qualcosa: manda un modulo e, se serve, chiede conferma (vedi application.js).
  def pulsante(testo, percorso, metodo: :patch, classe: "leggero", conferma: nil, **parametri)
    button_to testo, percorso, method: metodo, params: parametri, class: [ "bottone", classe ], form: { class: "in-riga", data: { conferma: }.compact }
  end

  # La facciata del palazzo, con una finestra accesa per ogni condomino.
  COLONNE = 16
  PIANI = 2
  # Ordine in cui si accendono: sparse, ma sempre le stesse.
  ACCENSIONE = (0...COLONNE * PIANI).sort_by { |i| (i * 19 + 7) % (COLONNE * PIANI) }.freeze

  def facciata(accese)
    luci = ACCENSIONE.first(accese).to_set
    finestre = (0...COLONNE * PIANI).map do |i|
      x, y = 32 + (i % COLONNE) * 58, 26 + (i / COLONNE) * 52
      tag.rect(x:, y:, width: 26, height: 34, class: ("accesa" if luci.include?(i)))
    end
    portone = tag.path(d: "M465 150v-25a15 15 0 0 1 30 0v25z", class: "portone")
    tag.svg(safe_join([ tag.path(d: "M12 12h936v138H12z", class: "muro"), tag.path(d: "M0 6h960v8H0z", class: "cornicione"), *finestre, portone ]),
      viewBox: "0 0 960 150", class: "facciata", role: "img", aria: { label: conta(accese, "finestra accesa, una per ogni condomino", "finestre accese, una per ogni condomino") })
  end

  # I giorni da mostrare nel calendario: settimane intere, da lunedì.
  def giorni_del_mese(mese) = (mese.beginning_of_week..mese.end_of_month.end_of_week)

  def richieste_da_accettare
    @richieste_da_accettare ||= Request.accessible_by(current_ability, :accetta).where.not(user_id: current_user.id).count
  end
end
