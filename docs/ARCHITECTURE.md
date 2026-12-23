# Architettura

Un'applicazione Rails in un solo processo, con SQLite e i file nella cartella `storage`. Un condominio ha poche decine di persone: un database a parte o una coda di lavori aggiungerebbero solo pezzi da tenere in piedi.

## Dati

| Tabella | Che cosa contiene |
|:--|:--|
| `users` | Persone. `is_admin` è lo staff del sito; `google_*` il permesso di Google, cifrato |
| `condominios` | Condomini: indirizzo, coordinate, codice d'invito, cartella Drive e chi la possiede |
| `condominos` | Chi fa parte di quale condominio. `is_condo_admin` è l'amministratore |
| `requests` | Richieste di accesso in attesa |
| `posts`, `comments` | Bacheca |
| `events` | Eventi, con il numero di quello su Google Calendar |

I nomi vengono dalla prima versione. Un indice unico impedisce due iscrizioni o due richieste della stessa persona per lo stesso condominio.

## Permessi

Sono tutti in `app/models/ability.rb`, e ogni regola passa dall'iscrizione al condominio. Ogni azione deve dichiarare chi può farla: se una lo dimentica, Rails si ferma con un errore (`check_authorization`). `test/integration/permessi_test.rb` chiama gli indirizzi di condomini, persone, bacheca, eventi, richieste e pannello con cinque ruoli diversi, compreso chi amministra un altro condominio.

## Google

| Servizio | Quando | Con quale account |
|:--|:--|:--|
| Gmail | Inviti e messaggi | Di chi scrive |
| Calendar | Eventi, con i condomini tra gli invitati | Di chi crea l'evento |
| Drive | Cartella del condominio | Dell'amministratore che la crea |

- `GoogleApi` è l'unica strada: limiti di tempo, permesso rinnovato da solo, errori tradotti in frasi. Se il permesso è stato tolto, Google risulta scollegato.
- Prima si salva nel database, poi si chiama Google. Se fallisce, l'operazione resta valida e l'avviso dice che cosa manca.
- Senza Google, gli eventi partono per email con un allegato `.ics`. Una modifica aggiorna lo stesso evento nel calendario di chi l'ha ricevuto.
- Un accesso con Google non apre mai un account con password che ha lo stesso indirizzo: potrebbe averlo scritto qualcun altro. Si collega dalla pagina *Account*.

**Cartelle Drive.** La cartella intera è condivisa con gli amministratori, ogni sottocartella con un condomino. `permission_id` si scrive solo quando Google ha dato il permesso: se manca, nella pagina del condominio compare «Completa le cartelle». Chi esce perde l'accesso, i documenti restano. Se esce chi possiede la cartella, un altro amministratore ne crea una nuova.

## Pagine

Nessuna libreria nel browser. `application.js` fa quattro cose: conferme, doppi clic, copia negli appunti, posizione. Senza JavaScript il sito funziona, ma non chiede conferma prima di eliminare. La politica dei contenuti (CSP) accetta solo script e stili del sito.

## Limiti noti

- Le chiamate a Google e alla posta avvengono mentre la pagina aspetta. Creare la cartella Drive di un condominio con molte persone può richiedere un minuto.
- I limiti ai tentativi sono in memoria: si azzerano al riavvio e valgono per un solo processo.
- Il limite sui codici d'invito conta per indirizzo di rete, quindi lo condivide chi usa la stessa connessione.
- La ricerca per distanza trova solo i condomini di cui si è trovato l'indirizzo.
