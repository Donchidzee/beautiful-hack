// The Ministry of Health's register of pharmacies (open data, IODL 2.0), already built by scripts/build-pharmacies.mjs
// into data/build/farmacie/*.json, reduced to what the chat needs: address, town, coordinates.
// Run from the repository root: node prototipo/shared/strumenti/farmacie.mjs
//
// • No names: a pharmacy's registered name is often a company («… S.N.C. Di …»), a chain's brand or its owners'
//   names. The chat shows «Farmacia» with the address, which is all it takes to get there (rule 2). No «sells
//   online» flag (rule 5).
// • Coordinates: in the register many pharmacies share one placeholder point (246 in Rome alone). A point shared by 3
//   or more pharmacies is dropped, so the chat never gives a wrong distance; those pharmacies are still found by town.
import { readFileSync, readdirSync, writeFileSync } from "node:fs";

const CARTELLA = "data/build/farmacie";
const indice = JSON.parse(readFileSync("data/build/farmacie-index.json", "utf8"));

const righe = readdirSync(CARTELLA).filter((f) => f.endsWith(".json")).sort()
  .flatMap((f) => JSON.parse(readFileSync(`${CARTELLA}/${f}`, "utf8")));
const conteggio = new Map();
for (const r of righe) if (r[3] && r[4]) conteggio.set(`${r[3]},${r[4]}`, (conteggio.get(`${r[3]},${r[4]}`) ?? 0) + 1);

const comuni = [...new Set(righe.map((r) => r[2]))].sort((a, b) => a.localeCompare(b, "it"));
const numero = new Map(comuni.map((c, i) => [c, i]));
let senzaPunto = 0;
const farmacie = righe.map((r) => {
  const buono = r[3] && r[4] && conteggio.get(`${r[3]},${r[4]}`) < 3;
  if (!buono) senzaPunto++;
  return [r[1].replace(/\s+/g, " ").trim(), numero.get(r[2]), buono ? r[3] : 0, buono ? r[4] : 0];
});

const uscita = {
  fonte: { nome: "Ministero della Salute, elenco delle farmacie (open data)", url: "https://www.dati.salute.gov.it/" },
  aggiornato: indice.source,
  nota: "Ogni farmacia: [indirizzo, indice del comune, latitudine, longitudine]; 0 = posizione assente o non affidabile. Nessun nome: niente aziende, catene o titolari.",
  comuni,
  farmacie,
};
writeFileSync("prototipo/shared/farmacie.json", JSON.stringify(uscita));
console.log(`farmacie ${farmacie.length}, comuni ${comuni.length}, senza posizione affidabile ${senzaPunto}`);
