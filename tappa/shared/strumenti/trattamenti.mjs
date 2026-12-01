// Builds prototipo/shared/trattamenti.json: whether authorised treatments exist for an illness, from official data only.
// - EMA medicines report (reuse with acknowledgement): authorised human medicines, therapeutic area and indication;
// - AIFA open data «confezioni» (CC BY 4.0): which ATC codes are authorised in Italy;
// - AIFA lists of class A and class H medicines: which of them the national health service pays for.
// EMA and AIFA are joined on the ATC code. Kept: the indication text (for matching an illness), the ATC code and two
// flags. Dropped at once: medicine names, companies, prices. The app shows counts, never a medicine (rules 2, 5, 9).
// Usage: node trattamenti.mjs <dir> with the EMA .xlsx, confezioni.csv and the two «Classe-A/H_per_principio-attivo» CSVs.
import { readFileSync, writeFileSync, readdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const dir = process.argv[2] ?? ".";
const file = (re) => join(dir, readdirSync(dir).find((f) => re.test(f)));
export const AZIENDE = /\b(pfizer|astrazeneca|roche|novartis|sanofi|bayer|lilly|novo nordisk|glaxo\w*|gsk|menarini|angelini|zambon|chiesi|recordati|teva|sandoz|abbvie|amgen|boehringer|takeda|janssen|msd|merck|hospira|mylan|viatris|accord|zentiva|krka|stada|biogen|gilead|ratiopharm|hexal|aurobindo|bms|ipsen|servier|organon|pharmathen|baxter)\b/g;
const xmlText = (s) => s.replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'");
const csv = (path, enc = "latin1") => readFileSync(path, enc).replace(/^﻿/, "").split(/\r?\n/).filter(Boolean).map((r) => r.split(";"));

// AIFA: authorised ATC codes, and AIC → ATC
const conf = csv(file(/^confezioni\.csv$/), "utf8"); const hc = Object.fromEntries(conf[0].map((k, i) => [k, i]));
const atcItalia = new Set(); const atcDiAic = new Map();
for (const r of conf.slice(1)) {
  const atc = r[hc.CODICE_ATC]?.trim(); if (!atc) continue;
  atcDiAic.set(r[hc.CODICE_AIC]?.trim(), atc);
  if (r[hc.STATO_AMMINISTRATIVO]?.trim() === "Autorizzata") atcItalia.add(atc);
}
// AIFA class A and H (paid by the national health service): AIC → ATC
const atcRimborsati = new Set();
for (const f of readdirSync(dir).filter((f) => /^Classe-[AH]_per_principio-attivo.*\.csv$/.test(f))) {
  // The AIC code is recognised by its shape (9 digits): the class H header splits «Codice AIC» over two lines.
  for (const r of csv(join(dir, f))) {
    const aic = r.map((x) => x.trim()).find((x) => /^\d{9}$/.test(x));
    const atc = aic && atcDiAic.get(aic); if (atc) atcRimborsati.add(atc);
  }
}
// EMA: authorised human medicines (A category, D status, I therapeutic area, L ATC, P indication)
const xlsx = file(/medicines-output.*\.xlsx$/);
const condivise = [...execFileSync("unzip", ["-p", xlsx, "xl/sharedStrings.xml"], { maxBuffer: 1 << 28 }).toString().matchAll(/<si>([\s\S]*?)<\/si>/g)]
  .map((m) => xmlText([...m[1].matchAll(/<t[^>]*>([\s\S]*?)<\/t>/g)].map((x) => x[1]).join("")));
const foglio = execFileSync("unzip", ["-p", xlsx, "xl/worksheets/sheet1.xml"], { maxBuffer: 1 << 28 }).toString();
const medicinali = [];
for (const r of foglio.matchAll(/<row [^>]*>([\s\S]*?)<\/row>/g)) {
  const c = {};
  for (const x of r[1].matchAll(/<c r="([A-Z]+)\d+"([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g)) {
    const v = x[3]?.match(/<v>([\s\S]*?)<\/v>/)?.[1];
    c[x[1]] = v === undefined ? "" : (/t="s"/.test(x[2]) ? condivise[+v] : xmlText(v));
  }
  if (c.A !== "Human" || c.D !== "Authorised") continue;
  // Medicine names (brands, B) and active substances (G, H) are removed from the text: only illnesses stay (rule 2).
  let testo = ` ${(c.I + " ; " + c.P).toLowerCase().replace(/[^a-z0-9]+/g, " ").trim()} `;
  for (const nome of [c.B, c.G, c.H]) {
    for (const parte of (nome ?? "").toLowerCase().split(/[\/,;]+/).map((x) => x.replace(/[^a-z0-9]+/g, " ").trim()).filter((x) => x.length >= 3))
      testo = testo.split(` ${parte} `).join(" ");
  }
  // Company names also hide inside medicine names that are only half matched («… pfizer»): always drop them (rule 2).
  testo = testo.replace(AZIENDE, " ");
  testo = ` ${testo.replace(/\s+/g, " ").trim().slice(0, 1200)} `;
  const atc = (c.L ?? "").split(/[;,\s]+/).find((a) => /^[A-Z]\d\d[A-Z]{2}\d\d$/.test(a)) ?? "";
  medicinali.push([testo, atc, atc && atcItalia.has(atc) ? 1 : 0, atc && atcRimborsati.has(atc) ? 1 : 0]);
}
const uscita = {
  fonti: {
    ema: { nome: "Agenzia europea per i medicinali (EMA), medicinali autorizzati", url: "https://www.ema.europa.eu/en/medicines/download-medicine-data" },
    aifa: { nome: "AIFA, open data dei medicinali autorizzati e liste di fascia A e H (CC BY 4.0)", url: "https://www.aifa.gov.it/liste-farmaci-a-h" }},
  nota: "Per ogni medicinale autorizzato in Europa: il testo delle indicazioni senza il nome del medicinale, il codice ATC, se è autorizzato in Italia, se è in fascia A o H. Nessun nome di medicinale o di azienda.",
  medicinali };
writeFileSync(fileURLToPath(new URL("../trattamenti.json", import.meta.url)), JSON.stringify(uscita) + "\n");
console.log(`trattamenti.json: ${medicinali.length} EMA medicines, ${medicinali.filter((m) => m[2]).length} authorised in Italy, ${medicinali.filter((m) => m[3]).length} in class A or H; ${(JSON.stringify(uscita).length / 1048576).toFixed(1)} MB`);
