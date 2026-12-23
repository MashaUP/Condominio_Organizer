// Conferme, copia e posizione. Senza JavaScript il sito funziona lo stesso, solo senza queste comodità.

// <form data-conferma="…"> chiede prima di mandare. Un modulo già partito non parte due volte.
document.addEventListener("submit", (evento) => {
  const modulo = evento.target;
  if (evento.defaultPrevented) return;
  if ("inviato" in modulo.dataset || (modulo.dataset.conferma && !confirm(modulo.dataset.conferma))) return evento.preventDefault();
  modulo.dataset.inviato = "";
});
// Tornando indietro il browser può ridare la pagina com'era: i moduli tornano usabili.
addEventListener("pageshow", () => {
  for (const modulo of document.querySelectorAll("form[data-inviato]")) delete modulo.dataset.inviato;
});

// <button data-copia="#elemento"> copia il testo di quell'elemento.
for (const bottone of document.querySelectorAll("[data-copia]")) {
  const etichetta = bottone.textContent;
  bottone.hidden = false;
  bottone.addEventListener("click", async () => {
    const origine = document.querySelector(bottone.dataset.copia);
    try {
      await navigator.clipboard.writeText(origine.value ?? origine.textContent.trim());
      bottone.textContent = "Copiato";
    } catch {
      getSelection().selectAllChildren(origine);
      bottone.textContent = "Premi Ctrl+C";
    }
    setTimeout(() => { bottone.textContent = etichetta; }, 2500);
  });
}

// «Usa la mia posizione»: la chiede il browser, e il sito la usa solo per questa ricerca.
const vicino = document.querySelector("#vicino");
if (vicino && navigator.geolocation) {
  const esito = document.querySelector("#posizione");
  vicino.hidden = false;
  vicino.addEventListener("submit", (evento) => {
    evento.preventDefault();
    esito.textContent = "Cerco dove sei…";
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        vicino.elements.latitudine.value = coords.latitude.toFixed(3);
        vicino.elements.longitudine.value = coords.longitude.toFixed(3);
        vicino.submit();
      },
      () => { esito.textContent = "Posizione non disponibile: cerca per città."; },
      { timeout: 10000, maximumAge: 600000 },
    );
  });
}
