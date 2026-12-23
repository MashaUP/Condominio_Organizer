# Prove

## Comandi

| Comando | Che cosa prova |
|:--|:--|
| `ruby bin/controlla` | Versioni, documenti, collegamenti, segreti, sintassi e avvisi di Ruby |
| `ruby bin/brakeman --no-pager` | Difetti di sicurezza noti nel codice |
| `ruby bin/rails test` | Regole sui dati, permessi dei cinque ruoli, pagine, email, Google |
| `ruby bin/rails test:system` | I percorsi principali con clic veri in Chrome; nessuna pagina sborda da 320 a 1200 punti di larghezza |

Se Chrome non viene trovato, il suo percorso si indica con `BROWSER_PATH`.

A ogni push GitHub esegue tutto, poi costruisce il contenitore e controlla che il sito risponda.

## Servizi finti

`test/finti/google.rb` prende il posto di Google e di GitHub. Le risposte sono scritte seguendo la documentazione ufficiale di dicembre 2026, **non copiate da risposte vere**: se la documentazione sbaglia, sbagliano anche le prove. Le coordinate degli indirizzi sono finte.

## Non coperto

- Account Google veri, e quindi consenso, Gmail, Calendar e Drive dal vivo.
- Invio con una casella SMTP vera.
- Ricerca degli indirizzi su Nominatim.
- Safari e Firefox.

## Prova a mano con account veri

1. Compila `.env` con posta e Google, avvia, iscriviti con una password e crea un condominio con un indirizzo vero.
2. Cerca il condominio con «Usa la mia posizione» da un secondo account.
3. Manda un invito a un tuo indirizzo: devono arrivare codice e link.
4. In *Account* collega Google e accetta ogni voce.
5. Manda un messaggio ai condomini: deve partire dal tuo Gmail, senza mostrare gli altri destinatari.
6. Segna un'assemblea: deve comparire sul tuo Google Calendar e su quello degli invitati. Spostala, poi eliminala.
7. Crea la cartella Drive. Dal secondo account si deve vedere solo la propria sottocartella.
8. Carica un file dalla bacheca con ciascun account.
9. Fai uscire il secondo account: non deve più vedere la cartella.
10. Togli il permesso al sito dalle impostazioni del tuo account Google e segna un altro evento: il sito deve chiederti di ricollegarti.
