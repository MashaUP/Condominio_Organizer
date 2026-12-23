# «condominios» e «condominos» sono i plurali che Rails ricava da solo, usati fin dalla prima versione.
ActiveSupport::Inflector.inflections(:en) do |inflect|
  inflect.irregular "utente", "utenti"
end
