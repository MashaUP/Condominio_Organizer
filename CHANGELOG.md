# Novità

## 2.0.1 – 24 dicembre 2026

### Corretto
- **Nella pagina «Scrivi ai condomini» un nome molto lungo usciva dallo schermo dei telefoni piccoli.** I browser non lasciano restringere un gruppo di caselle sotto la sua parola più lunga. Ora il nome va a capo. Dipendeva dai caratteri installati: se n'è accorta la prova su GitHub.

## 2.0.0 – 23 dicembre 2026

Riscrittura della versione consegnata all'esame. È una versione maggiore perché il database va ricreato e le chiavi di Google vanno rifatte. Restano l'idea, i ruoli e le funzioni.

### Sicurezza
- **Un account creato con Google si apriva con qualsiasi password.** Il controllo rispondeva sempre sì. Ora serve Google, o la password giusta.
- **Tutti gli utenti condividevano lo stesso permesso Google**, salvato in un file: email ed eventi potevano partire dall'account di un altro. Ora ognuno ha il suo, cifrato nel database.
- **Chiunque poteva accettare o cancellare una richiesta di accesso**, anche la propria, aprendo un indirizzo. Ora solo chi amministra, e solo premendo un pulsante.
- **Chiunque poteva cancellare avvisi e commenti altrui**, e leggere o cambiare la bacheca e gli eventi di un condominio non suo indicandone il numero.
- L'elenco di tutti i condomini era visibile a chiunque fosse iscritto. Ora si trovano solo quelli della città cercata o vicini.
- L'amministratore poteva mandare email a indirizzi qualsiasi. Ora solo ai suoi condomini, che non vedono gli indirizzi degli altri.
- L'indirizzo di rete di chi cercava un condominio veniva mandato a un servizio esterno per ricavarne la posizione. Ora la posizione la chiede il browser, e solo se premi il pulsante.
- Limiti ai tentativi su accesso, codici d'invito, iscrizioni e messaggi. Dalle foto mostrate vengono tolti i dati della fotocamera, posizione compresa.

### Corretto
- **Cancellare un evento poteva spegnere il server.** In caso di errore il programma si chiudeva del tutto.
- **Senza le chiavi di Google non si poteva creare un condominio.** Ora Google è facoltativo dappertutto.
- **Il codice d'invito cambiava a ogni modifica del condominio**, e gli inviti già mandati smettevano di valere. Ora si cambia solo premendo «Cambia codice».
- **Un pagamento si ripeteva ogni settimana, per sempre**, sul calendario di Google. Ora è un evento solo, con l'avviso una settimana prima.
- **Un utente con dei commenti non si poteva eliminare.**
- Venivano rifiutati indirizzi giusti: con accenti, apostrofi o che iniziano con «Largo». Anche nomi e titoli avevano limiti troppo corti.
- Se se ne andava l'unico amministratore, il condominio restava senza. Ora il ruolo passa a chi è iscritto da più tempo.

### Nuovo
- La facciata del palazzo, con una finestra accesa per ogni condomino.
- Calendario del mese nella pagina del condominio.
- «Stato e aggiornamenti»: versione, ricerca di aggiornamenti e report da copiare.
- Se Google non risponde, il resto dell'operazione riesce lo stesso e il sito dice che cosa manca.
- Pagine rifatte, leggibili dal telefono e usabili da tastiera.

### Cambiato
- Rails 8.1 e Ruby 4 al posto di versioni non più aggiornate. SQLite al posto di PostgreSQL; niente più Node.js.
- **Le cartelle Drive stanno nel Drive dell'amministratore che le crea.** Prima erano di un account di servizio, che Google non permette più di usare per conservare file.
- I permessi chiesti a Google sono tre: mandare email, gestire gli eventi, usare i file creati dal sito.
- Le chiavi stanno nel file `.env`. L'indirizzo del sito e la casella di posta non sono più scritti nel codice.
- Le email sono di solo testo.
- Prove riscritte: prima servivano account veri.

### Tolto
- Risposte in formato JSON, che davano errore.

## 1.0.0 – 2022

Versione consegnata all'esame.
