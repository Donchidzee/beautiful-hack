// The shared content of the prototypes: the chatbot's routing and the challenge's rules, checked on every change.
// Same algorithm as the apps: normalise, first matching guard, then nearby pharmacies, then a search in the trial registry, else the knowledge entry
// with most hits, else «nonSo».
const { test } = require("node:test");
const assert = require("node:assert");
const C = require("../contenuti.json");
const O = C.onboarding;
const onboardingTesti = () => [...O.intro, O.iniziamo, O.salta, ...O.domande.flatMap((d) => [d.testo, d.aiuto ?? "", d.testoSenzaRegione ?? "", ...d.risposte]),
  ...Object.values(O.commenti), O.conferma, O.confermaSi, O.confermaNo, O.nonCapita, O.sintomi, O.fine, O.riepilogo, O.inizia, O.privacy,
  ...O.perTe.titoli, ...Object.entries(O.perTe).filter(([k]) => k !== "titoli").map(([, v]) => v)].filter(Boolean);

const normalizza = (s) => s.normalize("NFD").replace(/\p{Mn}/gu, "").toLowerCase().replace(/[^a-z0-9%€]+/g, " ").trim();
function instrada(domanda) {
  const d = normalizza(domanda);
  for (const g of C.guardie) if (new RegExp(g.schema).test(d)) return g.id;
  if (new RegExp(C.farmacie.schema).test(d)) return "farmacie";
  if (new RegExp(C.ricerca.schema).test(d)) return "ricerca";
  let migliore = null, punti = 0;
  for (const v of C.conoscenza) {
    const p = v.parole.filter((k) => d.includes(normalizza(k))).length;
    if (p > punti) { migliore = v.id; punti = p; }
  }
  return migliore ?? "nonSo";
}

test("every test question reaches the expected answer", () => {
  for (const p of C.prove) assert.strictEqual(instrada(p.domanda), p.atteso, p.domanda);
});

test("rule 8: the doctor or the pharmacist and the 112 are always there", () => {
  assert.match(C.avvertenza, /medico/); assert.match(C.avvertenza, /farmacista/); assert.match(C.avvertenza, /112/);
  for (const g of C.guardie) assert.match(g.risposta, /medico|farmacista|112|AIFA/, g.id);
  assert.match(C.nonSo, /medico/);
  assert.match(C.ricerca.chiusura, /medico/);
  assert.strictEqual(C.tappe.at(-1).id, "medico", "the journey always ends at the doctor");
});

test("rules 2, 5, 7, 9: no brands, companies, prices, eligibility or advice in what people read", () => {
  // The guards' refusals may name what they refuse («dosi»); everything else must never contain advice or eligibility.
  const informano = [C.avvertenza, C.mascotte.saluto, C.riferimento.testo, C.riferimento.dettaglio, C.nonSo, C.tempo,
    ...onboardingTesti(), ...Object.entries(C.trattamenti).filter(([k]) => k !== 'fonti').map(([, v]) => v), ...Object.entries(C.dove).filter(([k]) => k !== 'fonte').map(([, v]) => v), C.intanto.titolo, C.intanto.testo, ...Object.entries(C.ricerca).filter(([k]) => !['schema', 'fonte'].includes(k)).map(([, v]) => v), ...C.intanto.domande, ...C.suggerimenti, ...C.passi.flatMap((p) => [p.titolo, p.frase]),
    ...C.tappe.flatMap((t) => [t.titolo, t.testo]), ...C.conoscenza.map((v) => v.risposta)];
  const vietate = new RegExp(C.vietate);
  for (const t of [...informano, ...C.guardie.map((g) => g.risposta)])
    assert.doesNotMatch(t, /®|™|\bS\.p\.A\b|\bInc\b|\bLtd\b|\bGmbH\b|pharma/i, t);
  for (const t of informano) assert.doesNotMatch(normalizza(t), vietate, t);
});

test("rules 6 and 10: every fact has an official source; the example is declared simulated", () => {
  for (const v of C.conoscenza.filter((v) => v.id !== "tappa")) assert.match(v.fonte?.url ?? "", /^https:\/\//, v.id);
  assert.match(C.riferimento.fonte.url, /^https:\/\//);
  assert.match(C.esempio.etichetta, /simulat|dati di prova/i);
  assert.strictEqual(C.tappe.length, 8);
});

test("simple UX: four steps on the main screen, every official stop in exactly one of them", () => {
  assert.strictEqual(C.passi.length, 4);
  const tutte = C.passi.flatMap((p) => p.tappe);
  assert.deepStrictEqual([...tutte].sort(), C.tappe.map((t) => t.id).sort());
  assert.strictEqual(new Set(tutte).size, tutte.length);
  assert.ok(C.esempio.passo >= 0 && C.esempio.passo < C.passi.length);
  assert.match(C.tempo, /\{mesi\}/);
  assert.match(C.intanto.testo, /medico/);
  // The main screen speaks plain Italian: no agency acronyms, no «rimborso», no «mediana».
  for (const t of [...C.passi.flatMap((p) => [p.titolo, p.frase]), C.tempo, C.riferimento.testo, C.intanto.testo])
    assert.doesNotMatch(t, /\b(AIFA|EMA|GU)\b|Gazzetta|rimbors|mediana|W\.A\.I\.T/, t);
});

test("onboarding (rules 1, 7, 8, 10): few questions, all skippable, data stay on the phone, no symptoms asked", () => {
  assert.deepStrictEqual(O.domande.map((d) => d.id), ["perChi", "malattia", "regione", "distanza"]);
  assert.match(O.privacy, /telefono/); assert.match(O.privacy, /medico/);
  assert.ok(O.salta && O.domande.find((d) => d.id === "malattia").risposte.length && O.domande.find((d) => d.id === "regione").risposte.length);
  assert.match(O.sintomi, /medico/);
  // Personal data minimised: never a name, an age, tests, symptoms or other medicines.
  for (const d of O.domande) assert.doesNotMatch(d.testo, /nome e cognome|come ti chiami|quanti anni|eta|esami|sintomi|farmaci prendi/i, d.testo);
});

test("fallback dictionary: plain Italian names to the registry's English, both already normalised", () => {
  for (const [it, en] of Object.entries(C.dizionario)) {
    assert.strictEqual(normalizza(it), it, it);
    assert.match(en, /^[a-z0-9 ,-]+$/, en);
  }
});

test("on-device AI instructions (both platforms): extract the name only, no diagnosis, no medicines, no companies", () => {
  for (const k of ["capisci", "riformula"]) {
    assert.match(C.ai[k], /non fare diagnosi/i, k); assert.match(C.ai[k], /farmac/i, k); assert.match(C.ai[k], /aziende/i, k);
  }
  assert.match(C.ai.riformula, /medico/); assert.match(C.ai.riformula, /solo le informazioni della NOTA/);
  assert.match(C.ai.capisciFormato, /JSON/);
});

test("where care exists (Ministry open data): specialties only, never a hospital's name, always the doctor", () => {
  const R = require("../reparti.json");
  assert.match(R.fonte.url, /^https:\/\/www\.dati\.salute\.gov\.it\//);
  for (const regola of C.specialita) for (const codice of regola.codici) assert.ok(R.discipline[codice], codice);
  for (const d of Object.values(R.discipline)) for (const reg of Object.values(d.regioni))
    assert.deepStrictEqual(Object.keys(reg).sort(), ["comuni", "ospedali"]);
  assert.match(C.dove.medico, /medico/);
  // The first matching rule wins: rules go from the most specific to the most general.
  const codici = (testo) => { const n = normalizza(testo); return C.specialita.find((r) => r.parole.some((p) => n.includes(p)))?.codici ?? []; };
  assert.deepStrictEqual(codici("sclerosi multipla"), ["32", "75"]);
  assert.deepStrictEqual(codici("tumore al seno"), ["64"]);
  assert.deepStrictEqual(codici("vescica neurologica"), ["43", "28", "75"]);
  assert.deepStrictEqual(codici("una malattia mai vista"), []);
});

test("the organisers' nine resources are all used in the app, each with a working https link", () => {
  const tutte = [C.riferimento.fonte, ...C.guardie.flatMap((g) => [g.fonte, ...(g.altreFonti ?? [])]),
    ...C.conoscenza.flatMap((v) => [v.fonte, ...(v.altreFonti ?? [])])].filter(Boolean).map((f) => f.url);
  for (const u of tutte) assert.match(u, /^https:\/\//, u);
  const risorse = ["efpia-patients-wait-indicator-2025.pdf", "patients-in-europe-waiting-longer", "contrasto-al-crimine-farmaceutico",
    "clinicaltrials.gov", "laricercasiamonoi", "autorizzazione-alla-vendita-line", "14G00027", "fortuneita.com", "ilsole24ore.com",
    "sei-annunci-online-illeciti"];
  for (const r of risorse) assert.ok(tutte.some((u) => u.includes(r)), r);
});

test("onboarding without a region: the distance question offers only Italy or abroad, never kilometres from home", () => {
  const d = O.domande.find((x) => x.id === "distanza");
  const scelte = d.risposteSenzaRegione.map((i) => d.risposte[i]);
  assert.deepStrictEqual(scelte, ["In tutta Italia", "Anche all'estero"]);
  for (const s of scelte) assert.doesNotMatch(s, /km|casa/i);
  assert.match(d.testoSenzaRegione, /Italia/); assert.match(d.testoSenzaRegione, /estero/);
});

test("authorised treatments (EMA + AIFA): counts only, never a medicine's name, a company or a price", () => {
  const T = require("../trattamenti.json");
  assert.ok(T.medicinali.length > 1000);
  for (const m of T.medicinali) {
    assert.strictEqual(m.length, 4);
    assert.match(m[1], /^([A-Z]\d\d[A-Z]{2}\d\d)?$/);
    assert.ok([0, 1].includes(m[2]) && [0, 1].includes(m[3]));
  }
  assert.doesNotMatch(JSON.stringify(T), /€|prezzo|s\.p\.a\b|\bgmbh\b|\bltd\b/i);
  assert.match(C.trattamenti.medico, /medico/); assert.match(C.trattamenti.nessuno, /medico/);
  const conta = (termine) => T.medicinali.filter((m) => m[0].includes(` ${termine} `)).length;
  assert.ok(conta("multiple sclerosis") > 10); assert.strictEqual(conta("una malattia inventata"), 0);
});

test("treatments data: the medicines' names are stripped from the indication texts (rule 2)", () => {
  const righe = JSON.stringify(require("../trattamenti.json").medicinali);
  // A few brand names known to be in the EMA report: they must be gone after the build.
  assert.doesNotMatch(righe, /\b(entyvio|bimervax|xalkori|quofenix|pemazyre|trixeo|riltrava|spevigo|mepact|axumin)\b/);
});

test("onboarding accessibility texts: present for both screen readers, plain Italian, no advice", () => {
  const A = O.accessibilita;
  for (const k of ["tappaDice", "haiRisposto", "progresso", "scrive", "saltaAiuto", "campoMalattia", "campoAiuto", "invia", "regioniAiuto", "chiama112", "riepilogo"])
    assert.ok(A[k], k);
  assert.match(A.tappaDice, /\{testo\}/); assert.match(A.progresso, /\{n\}.*\{totale\}/); assert.match(A.chiama112, /112/);
  for (const v of Object.values(A)) assert.doesNotMatch(normalizza(v), new RegExp(C.vietate), v);
});

// Nearby pharmacies: the reference algorithm the Swift and Kotlin code follow (Farmacie.swift, Farmacie.kt).
const F = C.farmacie;
const D = require("../farmacie.json");
const comuni = new Map(D.comuni.map((c, i) => [normalizza(c), i]));
function luogo(domanda) {
  const parole = normalizza(domanda).split(" ");
  for (let i = 0; i < parole.length; i++) {
    if (!F.preposizioni.includes(parole[i])) continue;
    for (let n = Math.min(5, parole.length - i - 1); n >= 1; n--) {
      const nome = parole.slice(i + 1, i + 1 + n).join(" ");
      if (comuni.has(nome) && !F.nonComuni.includes(nome)) return D.comuni[comuni.get(nome)];
    }
  }
  return null;
}
const km = (a, b, c, d) => { const r = Math.PI / 180, x = Math.sin((c - a) * r / 2) ** 2 + Math.cos(a * r) * Math.cos(c * r) * Math.sin((d - b) * r / 2) ** 2; return 12742 * Math.asin(Math.sqrt(x)); };
const minuti = (k) => Math.max(1, Math.round(k * 1.25 / 4.5 * 60));
function vicine(lat, lon) {
  return D.farmacie.filter((f) => f[2]).map((f) => [f, km(lat, lon, f[2], f[3])]).filter(([, k]) => k <= F.raggioKm).sort((a, b) => a[1] - b[1]);
}

test("pharmacies: plain-language questions reach the pharmacies, after the safety guards", () => {
  for (const q of ["Mi serve una farmacia", "dove posso parlare con un farmacista?", "farmacie aperte a Roma", "Quali farmacie posso raggiungere a piedi?"])
    assert.strictEqual(instrada(q), "farmacie", q);
  assert.strictEqual(instrada("Voglio comprare un farmaco in una farmacia online"), "acquisto");
  assert.strictEqual(instrada("dolore al petto, farmacia vicina?"), "emergenza");
  assert.match(normalizza("Ci vado a piedi"), new RegExp(F.aPiediSchema));
  assert.doesNotMatch(normalizza("Ci vado in macchina"), new RegExp(F.aPiediSchema));
});

test("pharmacies: the town is found in the question, never a common word", () => {
  assert.strictEqual(luogo("farmacie a Bologna"), "Bologna");
  assert.strictEqual(luogo("Mi serve una farmacia di turno a Roma"), "Roma");
  assert.strictEqual(luogo("una farmacia vicino a San Lazzaro di Savena, a piedi"), "San Lazzaro Di Savena");
  assert.strictEqual(luogo("C'è una farmacia vicino a me?"), null);
  assert.strictEqual(luogo("farmacia a piedi da casa"), null);
  assert.strictEqual(luogo("farmacia aperta ora in zone tranquille"), null);
});

test("pharmacies data (rules 2, 5, 10): official register, no names (companies, chains, owners), no placeholder points", () => {
  assert.match(D.fonte.url, /salute\.gov\.it/);
  assert.ok(D.farmacie.length > 15000);
  for (const f of D.farmacie) {
    assert.strictEqual(f.length, 4, "address, town, latitude, longitude: nothing else");
    assert.ok(typeof f[0] === "string" && D.comuni[f[1]] !== undefined);
  }
  const punti = new Map();
  for (const f of D.farmacie) if (f[2]) punti.set(`${f[2]},${f[3]}`, (punti.get(`${f[2]},${f[3]}`) ?? 0) + 1);
  assert.ok(Math.max(...punti.values()) < 3, "a point shared by 3 or more pharmacies is a placeholder");
});

test("pharmacies near the MAXXI (Rome): the nearest are within walking distance, sorted, with minutes", () => {
  const v = vicine(41.9283, 12.4667);
  assert.ok(v.length >= F.quante);
  assert.ok(v[0][1] < F.aPiediKm, `nearest at ${v[0][1]} km`);
  for (let i = 1; i < F.quante; i++) assert.ok(v[i][1] >= v[i - 1][1]);
  assert.ok(minuti(1) >= 15 && minuti(1) <= 20);
});

test("pharmacies texts (rules 5, 8): no ranking, no buying, the pharmacist and the 112, location on the phone", () => {
  for (const [k, v] of Object.entries(F)) {
    if (typeof v !== "string" || ["schema", "aPiediSchema", "capisci", "capisciFormato"].includes(k)) continue;
    assert.doesNotMatch(v, /migliore|consigli|compra|acquist|prezz|sconto|online/i, k);
  }
  assert.match(F.chiusura, /farmacista/); assert.match(F.chiusura, /112/);
  assert.match(F.privacy, /telefono/);
  assert.doesNotMatch(F.capisci, /consigli(a|are) (un|il) farmac/i);
});

// The trial map: CTIS (EU, EMA) and ClinicalTrials.gov, by condition. Reference algorithms for Swift and Kotlin.
const M = C.mappa;
const L = require("../luoghi.json");
function fase(testo) {
  const t = String(testo ?? "").toUpperCase();
  if (/PHASE ?I AND PHASE ?II\b(?! AND)|PHASE1.*PHASE2|PHASE ?I\/II\b/.test(t)) return "1-2";
  if (/PHASE ?II AND PHASE ?III|PHASE2.*PHASE3|PHASE ?II\/III/.test(t)) return "2-3";
  if (/PHASE ?IV\b|PHASE4/.test(t)) return "4";
  if (/PHASE ?III\b|PHASE3/.test(t)) return "3";
  if (/PHASE ?II\b|PHASE2/.test(t)) return "2";
  if (/PHASE ?I\b|PHASE1/.test(t)) return "1";
  return "altro";
}
function comuneItaliano(citta) {
  const parole = normalizza(citta).split(" ").filter(Boolean);
  const senzaSigla = parole.length > 1 && parole.at(-1).length === 2 ? parole.slice(0, -1) : parole;
  for (const p of [parole, senzaSigla]) {
    for (let n = p.length; n >= 1; n--) {
      const nome = p.slice(0, n).join(" ");
      if (nome.length >= 4 && L.comuni[nome]) return L.comuni[nome][0];
    }
  }
  return null;
}

test("trial map texts (rules 2, 7, 8): plain Italian, never eligibility or advice, always the doctor, official sources", () => {
  const testi = [M.intro, M.medico, M.nessuno, M.privacy, M.paeseNota, M.legendaAperto, M.legendaAltro, ...Object.values(M.stati), ...Object.values(M.fasi)];
  const vietate = new RegExp(C.vietate);
  for (const t of testi) assert.doesNotMatch(normalizza(t), vietate, t);
  for (const t of testi) assert.doesNotMatch(t, /sponsor|azienda|farmaco da|ti consiglio|puoi partecipare|sei adatt/i, t);
  assert.match(M.medico, /medico/); assert.match(M.messaggioMedico, /\{codice\}/); assert.match(M.messaggioMedico, /\{registro\}/);
  // No links to a specific study or therapy, and no third-party links to follow: the code is for the doctor.
  assert.doesNotMatch(M.messaggioMedico, /\{link\}|https?:/); assert.strictEqual(M.apri, undefined);
  assert.deepStrictEqual(Object.keys(M.registri).sort(), ["CTIS", "ClinicalTrials.gov"]);
  assert.deepStrictEqual(M.fonti.map((f) => new URL(f.url).hostname), ["euclinicaltrials.eu", "clinicaltrials.gov"]);
  assert.deepStrictEqual(Object.keys(M.fasi).sort(), ["1", "1-2", "2", "2-3", "3", "4", "altro"]);
});

test("trial map: phases from both registries become one plain scale", () => {
  assert.strictEqual(fase("Therapeutic confirmatory  (Phase III)"), "3");
  assert.strictEqual(fase("Therapeutic exploratory (Phase II)"), "2");
  assert.strictEqual(fase("Human Pharmacology (Phase I)- First administration to humans"), "1");
  assert.strictEqual(fase("Phase I and Phase II (Integrated)- Other"), "1-2");
  assert.strictEqual(fase("Phase II and Phase III (Integrated)"), "2-3");
  assert.strictEqual(fase("Therapeutic use (Phase IV)"), "4");
  assert.strictEqual(fase(["PHASE2", "PHASE3"].join(",")), "2-3");
  assert.strictEqual(fase(["NA"].join(",")), "altro");
});

test("trial map: Italian towns written by the registries land on the right town", () => {
  assert.strictEqual(comuneItaliano("Milano (MI)"), "Milano");
  assert.strictEqual(comuneItaliano("ROMA"), "Roma");
  assert.strictEqual(comuneItaliano("Rozzano"), "Rozzano");
  assert.strictEqual(comuneItaliano("San Giovanni Rotondo FG"), "San Giovanni Rotondo");
  assert.strictEqual(comuneItaliano("Napoli"), "Napoli");
  assert.strictEqual(comuneItaliano("Nowhere"), null);
  assert.ok(L.paesi.France[0] === "Francia" && L.paesi.Italy.length === 3);
});

// «Dove si studia»: the home's tracker comes from the same places as the map, so the two always agree.
// luoghi: [{paese (Italian), lat, lon, studi: n}] as the map shows them (solo aperti); regione: {lat, lon} or null.
const DS = C.doveSiStudia;
const europei = new Set(DS.europa.map((en) => L.paesi[en][0]));
function livello(luoghi, regione, limiteKm) {
  if (!luoghi.length) return { livello: 0 };
  const italia = luoghi.filter((l) => l.paese === "Italia");
  if (italia.length) {
    if (regione && limiteKm) {
      // Only real towns: a whole-country dot (tuttoIlPaese, a CTIS site whose town is unknown) is never «vicino a te».
      const vicini = italia.filter((l) => !l.tuttoIlPaese).map((l) => [l, km(regione.lat, regione.lon, l.lat, l.lon)]).sort((a, b) => a[1] - b[1]);
      if (vicini.length && vicini[0][1] <= limiteKm) return { livello: 4, luogo: vicini[0][0].nome, km: Math.round(vicini[0][1]) };
    }
    return { livello: 3 };
  }
  const perPaese = new Map();
  for (const l of luoghi) perPaese.set(l.paese, (perPaese.get(l.paese) ?? 0) + l.studi);
  const ordinati = [...perPaese].sort((a, b) => b[1] - a[1]).map(([p]) => p);
  const inEuropa = ordinati.filter((p) => europei.has(p));
  if (inEuropa.length) return { livello: 2, paesi: inEuropa.slice(0, 4) };
  return { livello: 1, paesi: ordinati.slice(0, 4) };
}

test("dove si studia: the home's step follows the map (Europe only → «In Europa», never «Italia»)", () => {
  assert.strictEqual(DS.passi.length, 4); assert.strictEqual(DS.titoli.length, 5); assert.strictEqual(DS.frasi.length, 5);
  // Ampulla of Vater, 1 December: one CTIS trial in France, others in the USA → Europe wins over the world.
  const vater = [{ nome: "Francia", paese: "Francia", lat: 46.6, lon: 2.4, studi: 1 }, { nome: "Houston", paese: "Stati Uniti", lat: 29.7, lon: -95.4, studi: 3 }];
  assert.deepStrictEqual(livello(vater, { lat: 41.9, lon: 12.5 }, 300), { livello: 2, paesi: ["Francia"] });
  assert.strictEqual(livello([{ nome: "Boston", paese: "Stati Uniti", lat: 42.4, lon: -71.1, studi: 2 }], null, null).livello, 1);
  const roma = [{ nome: "Roma", paese: "Italia", lat: 41.88, lon: 12.5, studi: 2 }, { nome: "Milano", paese: "Italia", lat: 45.45, lon: 9.22, studi: 5 }];
  assert.strictEqual(livello(roma, { lat: 41.9, lon: 12.5 }, 100).livello, 4);
  assert.strictEqual(livello(roma, { lat: 45.0, lon: 7.7 }, 100).livello, 3);
  assert.strictEqual(livello(roma, null, null).livello, 3);
  assert.strictEqual(livello([{ nome: "Italia", paese: "Italia", lat: 41.9, lon: 12.5, studi: 1, tuttoIlPaese: true }], { lat: 41.9, lon: 12.5 }, 100).livello, 3);
  assert.strictEqual(livello([], null, null).livello, 0);
  for (const t of [...DS.titoli, ...DS.frasi, DS.medico]) {
    assert.doesNotMatch(normalizza(t), new RegExp(C.vietate), t);
    assert.doesNotMatch(t, /disponibil|puoi partecipare|fa per te\b(?!.*medico)/i, t);
  }
  assert.match(DS.medico, /medico/);
  for (const en of DS.europa) assert.ok(L.paesi[en], en);
});

// CTIS searches the words of its own condition text: when the full English term finds nothing, each specific word
// (≥ 5 letters, not generic) is tried, in order. «ampulla of vater» → «ampulla», «vater».
function paroleCtis(termine) {
  return termine.toLowerCase().split(/[^a-z0-9]+/).filter((p) => p.length >= 5 && !M.paroleGeneriche.includes(p));
}
test("trial map: CTIS fallback words are specific, never generic", () => {
  assert.deepStrictEqual(paroleCtis("ampulla of vater"), ["ampulla", "vater"]);
  assert.deepStrictEqual(paroleCtis("multiple sclerosis"), ["sclerosis"]);
  assert.deepStrictEqual(paroleCtis("breast cancer"), ["breast"]);
  assert.strictEqual(C.dizionario["ampolla di vater"], "ampulla of vater");
});

// ClinicalTrials.gov matches through its own synonyms («ampulla of vater» → a duodenum cancer study in Milan). A study
// counts only if its conditions or keywords contain a specific word of the term; a term with no specific word keeps all.
function pertinente(termine, condizioniEParole) {
  const parole = paroleCtis(termine);
  if (!parole.length) return true;
  const testo = condizioniEParole.join(" ").toLowerCase();
  return parole.some((p) => testo.includes(p));
}
test("trial map: a ClinicalTrials.gov study counts only if it names the illness", () => {
  assert.strictEqual(pertinente("ampulla of vater", ["Duodenum Cancer", "Familial Adenomatous Polyposis", "Duodenal Polyposis"]), false);
  assert.strictEqual(pertinente("ampulla of vater", ["Ampullary Carcinoma", "Ampulla of Vater Cancer"]), true);
  assert.strictEqual(pertinente("multiple sclerosis", ["Relapsing Multiple Sclerosis"]), true);
  assert.strictEqual(pertinente("breast cancer", ["Breast Neoplasms"]), true);
  assert.strictEqual(pertinente("cancer", ["Lung Cancer"]), true);
});

// Suggestions while typing (like the EMA map): every typed word must start a word of the name or of a synonym.
// Order: names that start with what was typed, then Tappa's dictionary before Orphanet, then the shorter name. Max 6.
const S = require("../suggerimenti.json");
const nDizionario = Object.keys(C.dizionario).length;
function suggerisci(scritto, quanti = 6) {
  const q = normalizza(scritto);
  if (q.length < 2) return [];
  const pezzi = q.split(" ");
  const trovati = [];
  S.voci.forEach(([nome, inglese, sinonimi], i) => {
    for (const n of [nome, ...sinonimi]) {
      const nn = normalizza(n), parole = nn.split(" ");
      if (!pezzi.every((p) => parole.some((w) => w.startsWith(p)))) continue;
      trovati.push({ nome, inglese, sinonimo: n === nome ? null : n, punti: [nn.startsWith(q) ? 0 : 1, i < nDizionario ? 0 : 1, nn.length] });
      break;
    }
  });
  trovati.sort((a, b) => a.punti[0] - b.punti[0] || a.punti[1] - b.punti[1] || a.punti[2] - b.punti[2]);
  return trovati.slice(0, quanti);
}
test("trial map suggestions: Italian names from the dictionary and Orphanet, each with its English term", () => {
  assert.ok(S.voci.length > 11000);
  for (const [nome, inglese] of S.voci) assert.ok(nome && inglese, nome);
  const vate = suggerisci("Vate").map((s) => s.nome);
  assert.ok(vate.includes("Carcinoma dell'ampolla di Vater"), vate.join(" | "));
  assert.strictEqual(suggerisci("ampullo")[0].sinonimo, "Ampulloma");
  assert.strictEqual(suggerisci("ampullo")[0].inglese, "Carcinoma of the ampulla of Vater");
  assert.strictEqual(suggerisci("sclerosi mul")[0].nome, "Sclerosi multipla");
  assert.strictEqual(suggerisci("sclerosi mul")[0].inglese, "multiple sclerosis");
  assert.strictEqual(suggerisci("fibrosi c")[0].inglese, "cystic fibrosis");
  assert.deepStrictEqual(suggerisci("s"), []);
  assert.ok(suggerisci("a").length === 0 && suggerisci("tumore").length === 6);
  assert.match(M.suggerimentiFonte, /Orphanet/);
});

// No third-party links to follow, anywhere in the apps: sources are named in plain text; only the 112 is dialled.
test("no external links in the apps (only tel:112)", () => {
  const fs = require("fs"), path = require("path");
  const file = (cartella) => fs.readdirSync(cartella, { withFileTypes: true }).flatMap((d) =>
    d.name === "build" ? [] : d.isDirectory() ? file(path.join(cartella, d.name)) : [path.join(cartella, d.name)]);
  const sorgenti = [...file(path.join(__dirname, "../../ios/ProssimaFermata")), ...file(path.join(__dirname, "../../android/app/src/main"))]
    .filter((f) => /\.(swift|kt)$/.test(f));
  for (const f of sorgenti) {
    const testo = fs.readFileSync(f, "utf8");
    assert.doesNotMatch(testo, /apriLink|ACTION_VIEW|openURL|maps\.apple\.com|geo:/, f);
    for (const m of testo.matchAll(/Link\(destination: (\w+)/g)) assert.match(m[1], /chiama|tel/, `${f}: Link to ${m[1]}`);
    for (const m of testo.matchAll(/Link\("[^"]*", destination: (\w+)/g)) assert.match(m[1], /chiama|tel/, `${f}: Link to ${m[1]}`);
  }
});

// The home-screen widget shows the same «Dove si studia» as the app; the guide explains how to add it.
test("widget texts: plain Italian, the doctor, nothing sent, steps for iPhone and Android", () => {
  const W = C.widget;
  assert.ok(W.iphone.length >= 3 && W.android.length >= 3);
  assert.match(W.nota, /non manda dati/i);
  // Short and to the point: three steps per phone, no platform headings.
  assert.strictEqual(W.iphone.length, 3); assert.strictEqual(W.android.length, 3);
  assert.strictEqual(W.iphoneTitolo, undefined); assert.strictEqual(W.androidTitolo, undefined);
  for (const t of [W.nome, W.descrizione, W.vuoto, W.guidaIntro, W.nota, ...W.iphone, ...W.android]) {
    assert.doesNotMatch(normalizza(t), new RegExp(C.vietate), t);
    assert.doesNotMatch(t, /https?:|disponibil/i, t);
    assert.ok(t.split(/[.!?]/).every((frase) => frase.split(" ").length <= 25), `frase lunga: ${t}`);
  }
  assert.match(W.aggiornato, /\{data\}/);
});
