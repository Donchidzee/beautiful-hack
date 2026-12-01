// Builds tappa/shared/suggerimenti.json: the names the trial map suggests while the person types, like the EMA
// trial map's condition suggestions, in Italian.
// - Tappa's own dictionary (contenuti.json «dizionario»): the common illnesses, with the registries' English term;
// - Orphanet's nomenclature of rare diseases (Orphadata, CC BY 4.0): the Italian name and synonyms already in rare.json,
//   joined on the OrphaCode with the English name of en_product1.xml.
// Choosing a suggestion searches the registries with its English name: no guess by the on-device model.
// Usage (from tappa/): node shared/strumenti/suggerimenti.mjs <path to en_product1.xml>
// (https://www.orphadata.com/data/xml/en_product1.xml)
import { readFileSync, writeFileSync } from "node:fs";

const xml = readFileSync(process.argv[2] ?? "en_product1.xml", "utf8");
const rare = JSON.parse(readFileSync("shared/rare.json", "utf8"));
const contenuti = JSON.parse(readFileSync("shared/contenuti.json", "utf8"));

const testo = (s) => s.replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&apos;/g, "'").trim();
const inglese = new Map();
for (const blocco of xml.split("<Disorder id=").slice(1)) {
  const codice = blocco.match(/<OrphaCode>(\d+)<\/OrphaCode>/)?.[1];
  const nome = blocco.match(/<Name lang="en">([^<]+)<\/Name>/)?.[1];
  if (codice && nome && !inglese.has(+codice)) inglese.set(+codice, testo(nome));
}

const maiuscola = (s) => s.charAt(0).toUpperCase() + s.slice(1);
// The dictionary's keys are normalised («tumore dell ampolla di vater»): give back the apostrophe before a vowel.
const leggibile = (s) => maiuscola(s.replace(/\b(dell|dall|nell|sull|all|l|d|un) (?=[aeiou])/g, "$1'"));
const voci = [];
for (const [it, en] of Object.entries(contenuti.dizionario)) voci.push([leggibile(it), en, []]);
let senzaInglese = 0;
for (const [codice, nome, sinonimi] of rare.malattie) {
  const en = inglese.get(codice);
  if (!en) { senzaInglese++; continue; }
  voci.push([nome, en, sinonimi]);
}

writeFileSync("shared/suggerimenti.json", JSON.stringify({
  fonte: { nome: "Orphanet, nomenclatura delle malattie rare (Orphadata, CC BY 4.0)", url: "https://www.orphadata.com/" },
  nota: "Ogni voce: [nome italiano, nome inglese per i registri, sinonimi italiani]. Prima le malattie comuni del dizionario di Tappa, poi Orphanet.",
  voci,
}));
console.log(`voci ${voci.length} (dizionario ${Object.keys(contenuti.dizionario).length}), Orphanet senza nome inglese ${senzaInglese}`);
