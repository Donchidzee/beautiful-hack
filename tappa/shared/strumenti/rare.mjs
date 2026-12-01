// Builds prototipo/shared/rare.json: what the app knows about rare diseases, from official open data only.
// - Orphanet (Orphadata, CC BY 4.0): the 11,000+ rare diseases with their Italian names and synonyms;
// - EMA medicines report (reuse with acknowledgement): how many medicines authorised in Europe mention the disease in
//   their therapeutic area or indication (a count, never a name);
// - AIFA list of medicines for rare diseases under law 648/96: whether at least one is listed (yes/no, never a name);
// - European Commission, ERN members in Italy: per network and region, how many hospitals belong to it (never a name).
// Usage: node rare.mjs <dir> where <dir> holds it_product1.xml, en_product1.xml, the AIFA CSV, the EMA .xlsx and
// ern-it.txt (the ERN «IT-Italy.pdf» turned into text with: xcrun swift pdf-testo.swift IT-Italy.pdf ern-it.txt).
import { readFileSync, writeFileSync, readdirSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const dir = process.argv[2] ?? ".";
const file = (re) => join(dir, readdirSync(dir).find((f) => re.test(f)));
const norm = (s) => s.normalize("NFD").replace(/\p{Mn}/gu, "").toLowerCase().replace(/[^a-z0-9%€]+/g, " ").trim();
const xmlText = (s) => s.replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'");

// 1. Orphanet, Italian and English names
function orphanet(path, lingua) {
  const t = readFileSync(path, "utf8"); const out = new Map();
  for (const m of t.matchAll(/<Disorder id="\d+">([\s\S]*?)<\/Disorder>\s*(?=<Disorder |<\/DisorderList)/g)) {
    const d = m[1];
    const code = d.match(/<OrphaCode>(\d+)<\/OrphaCode>/)?.[1];
    const nome = d.match(new RegExp(`<Name lang="${lingua}">([^<]+)</Name>`))?.[1];
    const tipo = d.match(/<DisorderGroup id="\d+">\s*<Name lang="\w+">([^<]+)<\/Name>/)?.[1] ?? "";
    const sinonimi = [...(d.match(/<SynonymList[\s\S]*?<\/SynonymList>/)?.[0] ?? "").matchAll(/<Synonym lang="\w+">([^<]+)<\/Synonym>/g)].map((x) => xmlText(x[1]));
    if (code && nome) out.set(code, { nome: xmlText(nome), sinonimi, tipo });
  }
  return out;
}
const it = orphanet(file(/^it_product1\.xml$/), "it");
const en = orphanet(file(/^en_product1\.xml$/), "en");

// 2. EMA: authorised human medicines, therapeutic area (MeSH) and indication, read from the .xlsx with `unzip`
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
  // A: category, D: status, I: therapeutic area (MeSH), P: therapeutic indication
  if (c.A === "Human" && c.D === "Authorised") medicinali.push(` ${(c.I + " ; " + c.P).toLowerCase().replace(/[^a-z0-9]+/g, " ")} `);
}

// 3. AIFA law 648/96, list for rare diseases (indications in Italian)
const aifa = readFileSync(file(/lista-farmaci-malattie-rare.*\.csv$/), "latin1").split(/\r?\n/).slice(3).map((r) => ` ${norm(r)} `).join("\n");

// 4. ERN members in Italy: per network and region (hospital names are read to find the city, then dropped)
const citta = {
  "Campania": ["naples", "napoli", "salerno", "caserta", "avellino", "benevento", "santobono", "cardarelli", "federico ii", "vanvitelli", "monaldi"],
  "Lazio": ["rome", "roma", "bambino gesu", "gemelli", "umberto i", "tor vergata", "sant andrea", "san camillo", "spallanzani", "latina", "viterbo"],
  "Lombardia": ["milan", "milano", "bergamo", "brescia", "pavia", "monza", "varese", "crema", "lecco", "como", "cremona", "mantova", "rozzano", "besta", "niguarda", "san raffaele", "humanitas", "mondino", "medea", "bosisio", "sacco", "maugeri", "policlinico di milano", "fatebenefratelli", "san gerardo", "papa giovanni"],
  "Piemonte": ["turin", "torino", "novara", "alessandria", "cuneo", "orbassano", "candiolo", "san luigi", "maggiore della carita"],
  "Toscana": ["florence", "firenze", "pisa", "pisan", "siena", "meyer", "careggi", "arezzo", "livorno", "lucca"],
  "Liguria": ["genoa", "genova", "gaslini", "san martino", "pietra ligure"],
  "Emilia-Romagna": ["bologna", "modena", "ferrara", "parma", "reggio emilia", "rimini", "piacenza", "ravenna", "rizzoli", "sant orsola", "meldola"],
  "Veneto": ["padua", "padova", "verona", "venice", "venezia", "treviso", "vicenza", "negrar", "aoui verona", "conegliano"],
  "Friuli-Venezia Giulia": ["trieste", "udine", "aviano", "burlo", "pordenone"],
  "Trentino-Alto Adige": ["trento", "bolzano"],
  "Marche": ["ancona", "lancisi", "salesi", "umberto i g m lancisi"],
  "Umbria": ["perugia", "terni"],
  "Abruzzo": ["pescara", "chieti", "l aquila", "teramo"],
  "Molise": ["campobasso", "pozzilli"],
  "Puglia": ["bari", "lecce", "foggia", "taranto", "brindisi", "san giovanni rotondo", "casa sollievo"],
  "Basilicata": ["potenza", "matera"],
  "Calabria": ["catanzaro", "cosenza", "reggio calabria"],
  "Sicilia": ["palermo", "catania", "messina", "giaccone", "villa sofia", "g martino", "troina", "oasi maria"],
  "Sardegna": ["cagliari", "sassari", "monserrato", "brotzu"],
  "Valle d'Aosta": ["aosta"]};
const regioneDi = (nome) => { const n = ` ${norm(nome)} `; return Object.entries(citta).find(([, cc]) => cc.some((x) => n.includes(` ${x} `)))?.[0]; };
const ern = {}; let ospedale = null; let senzaRegione = new Set();
for (const riga of readFileSync(file(/^ern-it\.txt$/), "utf8").split("\n").map((s) => s.trim())) {
  if (!riga || riga === "•" || riga.startsWith("===") || /^Working for patients|^Italy$|^MEMBERS ERN$/.test(riga)) continue;
  if (riga.endsWith("•")) { ospedale = riga.replace(/•$/, "").trim(); continue; }
  if (!ospedale) continue;
  const rete = riga.replace(/[^\w-]/g, "");
  const reg = regioneDi(ospedale);
  const r = (ern[rete] ??= { ospedali: new Set(), regioni: {} });
  r.ospedali.add(ospedale);
  if (reg) (r.regioni[reg] ??= new Set()).add(ospedale); else senzaRegione.add(ospedale);
}
for (const [k, r] of Object.entries(ern)) ern[k] = { italia: r.ospedali.size, regioni: Object.fromEntries(Object.entries(r.regioni).map(([g, s]) => [g, s.size])) };

// 5. One row per disease: [ORPHAcode, Italian name, synonyms, EMA count, AIFA 648 (0/1)]
const conta = (nomi) => {
  const chiavi = [...new Set(nomi.map((n) => ` ${n.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim()} `).filter((n) => n.length >= 10))];
  return chiavi.length ? medicinali.filter((m) => chiavi.some((k) => m.includes(k))).length : 0;
};
const malattie = [];
for (const [code, d] of it) {
  const e = en.get(code);
  const ema = e ? conta([e.nome, ...e.sinonimi]) : 0;
  const nomiIt = [d.nome, ...d.sinonimi].map(norm).filter((n) => n.length >= 8);
  const legge648 = nomiIt.some((n) => aifa.includes(` ${n} `)) ? 1 : 0;
  malattie.push([+code, d.nome, d.sinonimi, ema, legge648]);
}
const uscita = {
  fonti: {
    orphanet: { nome: "Orphanet, nomenclatura delle malattie rare (Orphadata, CC BY 4.0)", url: "https://www.orphadata.com/" },
    ema: { nome: "Agenzia europea per i medicinali (EMA), medicinali autorizzati", url: "https://www.ema.europa.eu/en/medicines/download-medicine-data" },
    aifa: { nome: "AIFA, farmaci per malattie rare della legge 648/96", url: "https://www.aifa.gov.it/legge-648-96" },
    ern: { nome: "Commissione europea, membri delle reti di riferimento europee (ERN) in Italia", url: "https://health.ec.europa.eu/european-reference-networks/overview_en" }},
  nota: "Solo conteggi e regioni: nessun nome di farmaco, azienda o ospedale.",
  ern, malattie };
const qui = fileURLToPath(new URL("../rare.json", import.meta.url));
writeFileSync(qui, JSON.stringify(uscita) + "\n");
const conEma = malattie.filter((m) => m[3] > 0).length, con648 = malattie.filter((m) => m[4]).length;
console.log(`rare.json: ${malattie.length} diseases (${conEma} with EMA medicines, ${con648} in AIFA 648 rare list), ${Object.keys(ern).length} ERNs, ${(JSON.stringify(uscita).length / 1048576).toFixed(1)} MB; ERN hospitals without a region: ${senzaRegione.size}`);
if (senzaRegione.size) console.log("  " + [...senzaRegione].join(" | "));
