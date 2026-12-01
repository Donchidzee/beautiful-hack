// Builds tappa/shared/viaggi.json: the real journey of new treatments, from official open data only.
// - EMA medicines report (reuse with acknowledgement): authorised human medicines with their real dates
//   (start of evaluation, CHMP opinion, European authorisation) and special pathways (orphan, conditional, PRIME…);
// - AIFA open data «confezioni» (CC BY 4.0): whether the medicine has Italian packs, and whether it is hospital-only.
// Generics and biosimilars are left out: the journey is about new treatments.
// Medicine and company names are used only to join EMA and AIFA and are never written out (rules 2, 5, 9):
// the app sees the therapeutic area, the EMA code (for the doctor), dates and flags.
// Usage: node viaggi.mjs <dir> with the EMA medicines-output .xlsx and AIFA confezioni.csv
import { readFileSync, writeFileSync, readdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const dir = process.argv[2] ?? ".";
const file = (re) => join(dir, readdirSync(dir).find((f) => re.test(f)));
const xmlText = (s) => s.replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'");
const key = (s) => (s ?? "").normalize("NFD").replace(/[̀-ͯ]/g, "").toUpperCase().replace(/[^A-Z0-9]+/g, " ").trim();

// AIFA: names and active ingredients with authorised Italian packs; hospital-only supply
const righe = readFileSync(file(/^confezioni\.csv$/), "utf8").split(/\r?\n/);
const testa = righe.shift().split(";").map((x) => x.replace(/"/g, ""));
const col = Object.fromEntries(testa.map((k, i) => [k, i]));
const italia = new Map(); // key -> {ospedale: bool}
for (const r of righe) {
  if (!r) continue;
  const c = r.split(/;(?=(?:[^"]*"[^"]*")*[^"]*$)/).map((x) => x.replace(/^"|"$/g, ""));
  if (c[col.STATO_AMMINISTRATIVO] !== "Autorizzata") continue;
  const osp = /ambiente ospedaliero/i.test(c[col.FORNITURA] ?? "");
  for (const k of [key(c[col.DENOMINAZIONE]), ...(c[col.PA_ASSOCIATI] ?? "").split("/").map(key)]) {
    if (!k) continue;
    const e = italia.get(k) ?? { ospedale: true }; e.ospedale &&= osp; italia.set(k, e);
  }
}

// EMA medicines report: read columns by their header, not by position
const xlsx = file(/medicines-output.*\.xlsx$/);
const condivise = [...execFileSync("unzip", ["-p", xlsx, "xl/sharedStrings.xml"], { maxBuffer: 1 << 28 }).toString().matchAll(/<si>([\s\S]*?)<\/si>/g)]
  .map((m) => xmlText([...m[1].matchAll(/<t[^>]*>([\s\S]*?)<\/t>/g)].map((x) => x[1]).join("")));
const foglio = execFileSync("unzip", ["-p", xlsx, "xl/worksheets/sheet1.xml"], { maxBuffer: 1 << 28 }).toString();
let H = null;
const data = (s) => { const m = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec((s ?? "").trim()); return m ? `${m[3]}-${m[2]}-${m[1]}` : null; };
const si = (s) => /^yes$/i.test((s ?? "").trim());
const viaggi = [];
for (const r of foglio.matchAll(/<row [^>]*>([\s\S]*?)<\/row>/g)) {
  const c = {};
  for (const x of r[1].matchAll(/<c r="([A-Z]+)\d+"([^>]*?)(?:\/>|>([\s\S]*?)<\/c>)/g)) {
    const v = x[3]?.match(/<v>([\s\S]*?)<\/v>/)?.[1];
    const inline = /t="inlineStr"/.test(x[2]) ? [...(x[3] ?? "").matchAll(/<t[^>]*>([\s\S]*?)<\/t>/g)].map((t) => xmlText(t[1])).join("") : null;
    c[x[1]] = inline ?? (v === undefined ? "" : (/t="s"/.test(x[2]) ? condivise[+v] : xmlText(v)));
  }
  if (!H) { if (Object.values(c).includes("Category")) { H = Object.fromEntries(Object.entries(c).map(([k, v]) => [v.replace(/\s+/g, " ").trim(), k])); if (process.env.DEBUG) console.log(Object.keys(H).filter((k) => /date/i.test(k))); } continue; }
  const g = (name) => c[H[name]] ?? "";
  if (g("Category") !== "Human" || g("Medicine status") !== "Authorised") continue;
  if (si(g("Generic")) || si(g("Biosimilar"))) continue;
  const ue = data(g("Marketing authorisation date")) ?? data(g("European Commission decision date"));
  if (!ue) continue;
  const chiavi = [key(g("Name of medicine")), ...g("International non-proprietary name (INN) / common name").split(/[\/,;]+/).map(key)].filter(Boolean);
  const it = chiavi.map((k) => italia.get(k)).find(Boolean);
  viaggi.push({
    aree: g("Therapeutic area (MeSH)").split(/\s*;\s*/).map((x) => x.trim().toLowerCase()).filter(Boolean),
    codice: g("EMA product number"),
    date: { valutazione: data(g("Start of evaluation date")) ?? data(g("Start of rolling review date")), parere: data(g("Opinion adopted date")), europa: ue },
    percorsi: ["Orphan medicine", "Conditional approval", "PRIME: priority medicine", "Accelerated assessment", "Advanced therapy", "Exceptional circumstances"]
      .filter((f) => si(g(f))).map((f) => ({ "Orphan medicine": "orfano", "Conditional approval": "condizionata", "PRIME: priority medicine": "prime", "Accelerated assessment": "accelerata", "Advanced therapy": "avanzata", "Exceptional circumstances": "eccezionale" })[f]),
    italia: it ? (it.ospedale ? "ospedale" : "si") : "no",
  });
}
viaggi.sort((a, b) => b.date.europa.localeCompare(a.date.europa));
const uscita = {
  fonti: {
    ema: { nome: "Agenzia europea per i medicinali (EMA), medicinali autorizzati", url: "https://www.ema.europa.eu/en/medicines/download-medicine-data" },
    aifa: { nome: "AIFA, open data dei medicinali autorizzati (CC BY 4.0)", url: "https://www.aifa.gov.it/dati-aperti" } },
  nota: "Le cure nuove autorizzate in Europa (senza generici e biosimilari), con le date vere di EMA e se hanno confezioni in Italia. Nessun nome di medicinale o di azienda: il codice EMA serve al medico per ritrovarla.",
  aggiornato: new Date().toISOString().slice(0, 10),
  viaggi };
writeFileSync(fileURLToPath(new URL("../viaggi.json", import.meta.url)), JSON.stringify(uscita) + "\n");
const n = (f) => viaggi.filter(f).length;
console.log(`viaggi.json: ${viaggi.length} new EU treatments; in Italy ${n((v) => v.italia !== "no")} (hospital-only ${n((v) => v.italia === "ospedale")}), not yet ${n((v) => v.italia === "no")}; last 24 months ${n((v) => v.date.europa >= "2024-12-01")}, of which not in Italy ${n((v) => v.date.europa >= "2024-12-01" && v.italia === "no")}; ${(JSON.stringify(uscita).length / 1024).toFixed(0)} KB`);
