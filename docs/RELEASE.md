# Pubblicare una versione

1. Aggiorna `version.json` (versione, data, novità) e `CHANGELOG.md`.
2. Esegui `ruby bin/controlla`, `ruby bin/rails test` e `ruby bin/rails test:system`.
3. Carica i file su `main` e aspetta che *CI* sia verde.
4. Pubblica la release con il tag `vx.y.z`. Il workflow controlla che coincida con la versione, ripete le prove e allega lo zip con il suo SHA-256. Rilanciandolo, lo zip viene sostituito.

**Discord.** Con il segreto `DISCORD_WEBHOOK_URL` (*Settings › Secrets and variables › Actions*) la release viene annunciata anche lì. Senza, compare solo un avviso.

**Cambiare un link.** Modifica `links.json` e aumenta `revision`: il sito lo rilegge entro 12 ore, senza una versione nuova. `enabled: false` nasconde un link.

**Repository con un altro nome.** Cambia l'indirizzo `github` in `links.json`: da lì il sito ricava dove cercare gli aggiornamenti.

**Aggiornare Ruby.** La versione sta in `.ruby-version`, `Dockerfile` e `Gemfile.lock`: `ruby bin/controlla` si ferma se non coincidono.
