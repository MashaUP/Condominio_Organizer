# Sicurezza e privacy

**Che cosa salva.** Nome, email, password cifrata (bcrypt), foto se caricata, condomini, avvisi, commenti, eventi. Per chi collega Google, il permesso ricevuto, cifrato con una chiave ricavata da `SECRET_KEY_BASE`. Tutto resta nel volume `dati`.

**Che cosa esce.**
- L'indirizzo del condominio va a [Nominatim](https://nominatim.org/) (OpenStreetMap), per trovarne le coordinate. Mai quello delle persone.
- Con Google collegato: email, eventi con gli indirizzi degli invitati, cartelle e file caricati.
- Per versione e link, una lettura da GitHub. Nessuna statistica.

**La posizione.** «Usa la mia posizione» la chiede al browser. Viene arrotondata a circa 100 metri, usata per quella ricerca e non salvata.

**Chi vede che cosa.** I condomini vedono nome e foto degli altri, non l'email. La vedono lo staff del sito e, su Google, l'amministratore che crea eventi e cartelle. Chi manda un'email dal sito mostra il proprio indirizzo a chi la riceve, per avere risposta.

**Le chiavi.** Stanno solo in `.env`, che non va pubblicato. Se succede, cancellare il file non basta, perché resta nella storia: annulla le chiavi nella console di Google, cambia la password della casella e `SECRET_KEY_BASE`. Cambiandola, tutti devono rientrare e chi aveva collegato Google deve rifarlo.

**Fuori dal tuo computer.** Così com'è, il sito risponde solo a chi lo apre dal computer che lo ospita. Per metterlo in rete:
1. metti davanti un proxy con un certificato (per esempio Caddy o nginx) che passa le richieste alla porta 3000 con gli header `Host` e `X-Forwarded-For`;
2. scrivi in `APP_URL` l'indirizzo `https` e registralo anche nella console di Google: il sito accetterà solo quello e userà cookie sicuri;
3. fai copie di riserva.

**Copie di riserva.**

```bash
docker compose exec sito sqlite3 storage/production.sqlite3 ".backup storage/copia.sqlite3"
docker compose cp sito:/rails/storage ./copia
```

**Segnalazioni.** Dalla scheda *Security* del repository, con *Report a vulnerability*, oppure su [Discord](https://discord.gg/EPsbQCuAkx) senza dettagli in pubblico.
