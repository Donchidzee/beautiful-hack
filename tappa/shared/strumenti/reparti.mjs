// Builds prototipo/shared/reparti.json from the Ministry of Health open data «Posti letto per stabilimento ospedaliero e
// disciplina» (IODL 2.0): for every specialty and region, how many hospitals have that ward and in which towns.
// No hospital names are kept: the app says where care exists, never which centre to choose (rules 5 and 6).
// Usage: node prototipo/shared/strumenti/reparti.mjs [local csv]
import { readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const URL_DATI = "https://www.dati.salute.gov.it/sites/default/files/2025-07/Posti%20letto%20per%20stabilimento%20ospedaliero%20e%20disciplina_2023_0.csv";
const testo = process.argv[2] ? readFileSync(process.argv[2], "utf8") : await (await fetch(URL_DATI)).text();
const righe = testo.replace(/^﻿/, "").split(/\r?\n/).filter(Boolean).map((r) => r.split(";"));
const h = Object.fromEntries(righe[0].map((k, i) => [k.trim(), i]));
const regioni = {
  "PIEMONTE": "Piemonte", "VALLE D`AOSTA": "Valle d'Aosta", "LOMBARDIA": "Lombardia", "PROV. AUTON. BOLZANO": "Trentino-Alto Adige",
  "PROV. AUTON. TRENTO": "Trentino-Alto Adige", "VENETO": "Veneto", "FRIULI VENEZIA GIULIA": "Friuli-Venezia Giulia", "LIGURIA": "Liguria",
  "EMILIA ROMAGNA": "Emilia-Romagna", "TOSCANA": "Toscana", "UMBRIA": "Umbria", "MARCHE": "Marche", "LAZIO": "Lazio", "ABRUZZO": "Abruzzo",
  "MOLISE": "Molise", "CAMPANIA": "Campania", "PUGLIA": "Puglia", "BASILICATA": "Basilicata", "CALABRIA": "Calabria", "SICILIA": "Sicilia",
  "SARDEGNA": "Sardegna"};
const titolo = (s) => s.trim().toLowerCase().replace(/(^|[\s'-])\p{L}/gu, (m) => m.toUpperCase());
const discipline = {};
const sconosciute = new Set();
for (const r of righe.slice(1)) {
  const codice = r[h["Codice disciplina"]]?.trim();
  const regione = regioni[r[h["Descrizione Regione"]]?.trim()];
  if (!codice || !regione) { if (!regione) sconosciute.add(r[h["Descrizione Regione"]]); continue; }
  const nome = r[h["Descrizione disciplina"]].trim().toLowerCase().replace("unita`", "unità").replace(/`/g, "'");
  const d = (discipline[codice] ??= { nome, regioni: {} });
  const reg = (d.regioni[regione] ??= { strutture: new Set(), comuni: {} });
  const struttura = r[h["Codice struttura"]].trim() + "-" + r[h["Subcodice"]].trim();
  if (!reg.strutture.has(struttura)) {
    reg.strutture.add(struttura);
    const comune = titolo(r[h["Comune"]]);
    reg.comuni[comune] = (reg.comuni[comune] ?? 0) + 1;
  }
}
for (const d of Object.values(discipline))
  for (const [nome, reg] of Object.entries(d.regioni))
    d.regioni[nome] = { ospedali: reg.strutture.size, comuni: Object.fromEntries(Object.entries(reg.comuni).sort((a, b) => b[1] - a[1])) };
const uscita = {
  fonte: { nome: "Ministero della Salute, Posti letto per stabilimento ospedaliero e disciplina 2023 (IODL 2.0)",
           url: "https://www.dati.salute.gov.it/it/dataset/posti-letto-stabilimento-ospedaliero-e-disciplina-2023/" },
  anno: 2023, nota: "Per ogni specialità e regione: quanti ospedali hanno quel reparto e in quali comuni. Nessun nome di ospedale.",
  discipline };
const qui = fileURLToPath(new URL("../reparti.json", import.meta.url));
writeFileSync(qui, JSON.stringify(uscita) + "\n");
console.log(`reparti.json: ${Object.keys(discipline).length} specialties, ${righe.length - 1} rows read, ${(JSON.stringify(uscita).length / 1024).toFixed(0)} KB`, sconosciute.size ? `unknown regions: ${[...sconosciute]}` : "");
