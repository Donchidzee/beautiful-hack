// Builds prototipo/shared/luoghi.json: where to put a trial site on the map when the registry gives a town, not a point.
// - Italian towns: the mean of the reliable points of the town's pharmacies in the Ministry of Health's register
//   (open data, IODL 2.0; placeholder points shared by 3+ pharmacies are dropped), else the province's mean point.
// - Countries: Italian name and an approximate centre (the capital's coordinates, public geographic facts), used to
//   group a country's sites, like the EMA trial map's «View sites by: Country».
// Run from the repository root: node prototipo/shared/strumenti/luoghi.mjs
import { readFileSync, readdirSync, writeFileSync } from "node:fs";

const normalizza = (s) => s.normalize("NFD").replace(/\p{Mn}/gu, "").toLowerCase().replace(/[^a-z0-9%€]+/g, " ").trim();
const indice = JSON.parse(readFileSync("data/build/farmacie-index.json", "utf8"));
const righe = readdirSync("data/build/farmacie").filter((f) => f.endsWith(".json"))
  .flatMap((f) => JSON.parse(readFileSync(`data/build/farmacie/${f}`, "utf8")));
const conteggio = new Map();
for (const r of righe) if (r[3] && r[4]) conteggio.set(`${r[3]},${r[4]}`, (conteggio.get(`${r[3]},${r[4]}`) ?? 0) + 1);
const somme = new Map();
for (const r of righe) {
  if (!r[3] || !r[4] || conteggio.get(`${r[3]},${r[4]}`) >= 3) continue;
  const s = somme.get(r[2]) ?? [0, 0, 0];
  s[0] += r[3]; s[1] += r[4]; s[2]++;
  somme.set(r[2], s);
}
const comuni = {};
for (const [comune, prov] of Object.entries(indice.towns)) {
  const s = somme.get(comune);
  const p = indice.provinces[prov[0]];
  const punto = s ? [s[0] / s[2], s[1] / s[2]] : p && p[1] ? [p[1], p[2]] : null;
  if (punto) comuni[normalizza(comune)] = [comune, +punto[0].toFixed(4), +punto[1].toFixed(4)];
}

// English name in the registries → [Italian name, latitude, longitude].
const paesi = {
  Italy: ["Italia", 41.9, 12.5], France: ["Francia", 46.6, 2.4], Germany: ["Germania", 51.1, 10.4], Spain: ["Spagna", 40.4, -3.7],
  Portugal: ["Portogallo", 39.6, -8.0], Belgium: ["Belgio", 50.6, 4.6], Netherlands: ["Paesi Bassi", 52.2, 5.5],
  Luxembourg: ["Lussemburgo", 49.8, 6.1], Austria: ["Austria", 47.6, 14.1], Switzerland: ["Svizzera", 46.8, 8.2],
  Ireland: ["Irlanda", 53.2, -8.0], Denmark: ["Danimarca", 56.0, 10.0], Sweden: ["Svezia", 62.0, 15.5], Norway: ["Norvegia", 61.0, 9.5],
  Finland: ["Finlandia", 63.0, 26.0], Iceland: ["Islanda", 64.9, -18.6], Estonia: ["Estonia", 58.7, 25.5], Latvia: ["Lettonia", 56.9, 24.6],
  Lithuania: ["Lituania", 55.2, 23.9], Poland: ["Polonia", 52.1, 19.4], Czechia: ["Cechia", 49.8, 15.5], "Czech Republic": ["Cechia", 49.8, 15.5],
  Slovakia: ["Slovacchia", 48.7, 19.7], Hungary: ["Ungheria", 47.2, 19.4], Slovenia: ["Slovenia", 46.1, 14.8], Croatia: ["Croazia", 45.1, 15.2],
  Romania: ["Romania", 45.9, 24.9], Bulgaria: ["Bulgaria", 42.7, 25.5], Greece: ["Grecia", 39.1, 22.0], Cyprus: ["Cipro", 35.1, 33.4],
  Malta: ["Malta", 35.9, 14.4], Liechtenstein: ["Liechtenstein", 47.2, 9.6], "United Kingdom": ["Regno Unito", 53.0, -1.5],
  "United States": ["Stati Uniti", 39.8, -98.6], Canada: ["Canada", 56.1, -106.3], Mexico: ["Messico", 23.6, -102.5],
  Brazil: ["Brasile", -14.2, -51.9], Argentina: ["Argentina", -38.4, -63.6], Chile: ["Cile", -35.7, -71.5], Colombia: ["Colombia", 4.6, -74.3],
  Peru: ["Perù", -9.2, -75.0], China: ["Cina", 35.9, 104.2], Japan: ["Giappone", 36.2, 138.3], "Korea, Republic of": ["Corea del Sud", 35.9, 127.8],
  India: ["India", 20.6, 79.0], Israel: ["Israele", 31.0, 34.9], Turkey: ["Turchia", 39.0, 35.2], "Türkiye": ["Turchia", 39.0, 35.2],
  Egypt: ["Egitto", 26.8, 30.8], "South Africa": ["Sudafrica", -30.6, 22.9], Nigeria: ["Nigeria", 9.1, 8.7], Kenya: ["Kenya", -0.0, 37.9],
  Australia: ["Australia", -25.3, 133.8], "New Zealand": ["Nuova Zelanda", -40.9, 174.9], Taiwan: ["Taiwan", 23.7, 121.0],
  Singapore: ["Singapore", 1.35, 103.8], Thailand: ["Thailandia", 15.9, 100.99], Ukraine: ["Ucraina", 48.4, 31.2],
  Serbia: ["Serbia", 44.0, 21.0], "Russian Federation": ["Russia", 61.5, 105.3], Georgia: ["Georgia", 42.3, 43.4],
};

writeFileSync("prototipo/shared/luoghi.json", JSON.stringify({
  fonte: "Comuni: media dei punti delle farmacie nell'elenco del Ministero della Salute (open data). Paesi: centro approssimativo.",
  paesi,
  comuni,
}));
console.log(`comuni ${Object.keys(comuni).length}, paesi ${Object.keys(paesi).length}`);
