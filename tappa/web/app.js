// Tappa web: the same content, rules and data as the iPhone and Android apps (../shared), in any browser.
// Nothing leaves the device except the illness's English name, sent to the public registry ClinicalTrials.gov.
import { avviaSfondo, avviaVolto, umore, inizia, tempo, staInspirando, fermo, ridisegna } from "./calma.js?v=3";

const $ = (s, el = document) => el.querySelector(s);
const el = (tag, attr = {}, ...figli) => { const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attr)) { if (k === "class") e.className = v; else if (k.startsWith("on")) e.addEventListener(k.slice(2), v); else if (v !== false && v != null) e.setAttribute(k, v === true ? "" : v); }
  e.append(...figli.flat().filter((f) => f != null && f !== false)); return e; };
const carica = (f) => fetch(new URL(`../shared/${f}`, import.meta.url)).then((r) => r.json());
const normalizza = (s) => String(s ?? "").normalize("NFD").replace(/\p{Mn}/gu, "").toLowerCase().replace(/[^a-z0-9%€]+/g, " ").trim();
const ricorda = { leggi: (k, d) => { try { return JSON.parse(localStorage.getItem(k)) ?? d; } catch { return d; } }, scrivi: (k, v) => { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} } };

const [C, V] = await Promise.all([carica("contenuti.json"), carica("viaggi.json")]);
let farmacieDati = null, suggerimenti = null;
let profilo = ricorda.leggi("tappa.profilo", null);

avviaSfondo($("#sfondo"));
document.querySelectorAll(".volto").forEach(avviaVolto);
inizia();
$("#avvertenza").append(C.avvertenza.replace(/112\.?$/, ""), " ", el("a", { href: "tel:112" }, "112"));

// ───────────────────────── words → registries' English → the real journey (same rules as Viaggio.swift)
function dalDizionario(testo) {
  const t = ` ${normalizza(testo)} `;
  const chiavi = Object.keys(C.dizionario).filter((k) => t.includes(` ${k} `));
  if (!chiavi.length) return null;
  const k = chiavi.sort((a, b) => b.length - a.length)[0];
  return [k, C.dizionario[k]];
}
function viaggiPer(inglese) {
  if (!inglese) return [];
  const parole = inglese.toLowerCase().replace(/cancer|tumou?r/g, "neoplasms").split(/[^a-z0-9]+/)
    .filter((w) => w.length > 2 && !["disease", "the", "and", "type", "of"].includes(w)).map((w) => w === "neoplasms" ? w : w.slice(0, 6));
  const tumori = ["neoplasm", "carcinoma", "cancer", "tumo"];
  if (!parole.length) return [];
  return V.viaggi.filter((v) => v.aree.some((a) => parole.every((p) => p === "neoplasms" ? tumori.some((x) => a.includes(x)) : a.includes(p))));
}
const mesiDa = (iso) => { const d = new Date(iso), n = new Date(); return Math.max(0, (n.getFullYear() - d.getFullYear()) * 12 + n.getMonth() - d.getMonth() - (n.getDate() < d.getDate() ? 1 : 0)); };
const daQuanto = (iso) => { const m = mesiDa(iso); return m === 0 ? "poche settimane" : m === 1 ? "1 mese" : `${m} mesi`; };
const meseAnno = (iso) => new Date(iso).toLocaleDateString("it-IT", { month: "long", year: "numeric" });
const recente = () => { const tutte = viaggiPer(profilo?.inglese); return tutte.find((v) => mesiDa(v.date.europa) <= 60) ?? tutte[0] ?? null; };

// ───────────────────────── La tua cura
function mostraCura() {
  const v = recente();
  const passo = v ? (v.italia === "no" ? 2 : 3) : C.esempio.passo;
  const p = C.passi[passo];
  $("#cura-titolo").textContent = p.titolo;
  $("#cura-frase").textContent = v
    ? (v.italia === "no" ? `Una cura nuova per ${profilo.malattia} è stata approvata in Europa ${daQuanto(v.date.europa)} fa. In Italia non è ancora arrivata.`
       : `Una cura nuova per ${profilo.malattia} è stata approvata in Europa ed è già arrivata in Italia${v.italia === "ospedale" ? ", negli ospedali" : ""}.`)
    : p.frase;
  const ol = $("#cura-passi"); ol.replaceChildren(el("span", { class: "riempi", "aria-hidden": "true" }));
  C.passi.forEach((x, i) => ol.append(el("li", { class: i < passo ? "fatto" : i === passo ? "qui" : "", "aria-current": i === passo ? "step" : false }, x.breve)));
  requestAnimationFrame(() => requestAnimationFrame(() => { ol.querySelector(".riempi").style.width = `${(passo / 3) * 75}%`; }));
  $("#cura-etichetta").textContent = v ? `Approvata in Europa a ${meseAnno(v.date.europa)} · dati veri EMA e AIFA` : `${C.esempio.principioAttivo} · ${C.esempio.etichetta}`;
  umore($("#schermo-cura .volto"), passo >= 3 ? "felice" : passo <= 1 ? "pensa" : "calmo");
}

// ───────────────────────── «Cosa posso fare intanto?»: three tiles, one page each
const dlg = $("#intanto");
dlg.addEventListener("click", (e) => { if (e.target === dlg || e.target.closest("[data-chiudi]")) dlg.close(); });
const ICONE = { studi: '<svg viewBox="0 0 24 24"><path d="M12 21s-7-6-7-11a7 7 0 0 1 14 0c0 5-7 11-7 11z"/><circle cx="12" cy="10" r="2.5"/></svg>',
  medico: '<svg viewBox="0 0 24 24"><path d="M6 3v6a4 4 0 0 0 8 0V3M10 13v3a4 4 0 0 0 8 0v-2"/><circle cx="18" cy="12" r="2"/></svg>',
  pratico: '<svg viewBox="0 0 24 24"><path d="M3 7h6l2 2h10v10H3z"/></svg>' };
const tessera = (icona, titolo, sotto, azione) => { const i = el("span", { class: "icona", "aria-hidden": "true" }); i.innerHTML = ICONE[icona];
  return el("button", { class: "tessera vetro", onclick: azione }, i, el("span", {}, el("b", {}, titolo), el("span", {}, sotto))); };
const pagina = (titolo, ...contenuto) => { $("#t-intanto").textContent = titolo;
  $("#intanto-corpo").replaceChildren(el("button", { class: "link indietro", onclick: menuIntanto }, "‹ Indietro"), ...contenuto); };
function condividi(testo) { if (navigator.share) navigator.share({ text: testo }).catch(() => {}); else location.href = `mailto:?body=${encodeURIComponent(testo)}`; }
function menuIntanto() {
  $("#t-intanto").textContent = "Cosa posso fare intanto?";
  const v = recente();
  $("#intanto-corpo").replaceChildren(el("div", { class: "tessere" },
    tessera("studi", "Studi aperti", profilo?.malattia ? `Dove si studia una cura per ${profilo.malattia}` : "Dove si studia una cura", () => { dlg.close(); vai("studi"); if (profilo?.malattia) cercaStudi(profilo.malattia); }),
    tessera("medico", "Con il tuo medico", v?.italia === "no" ? "Le strade previste dalla legge" : "Le domande da fargli", () => paginaMedico(v)),
    tessera("pratico", "Il lato pratico", "Carte, rinnovi e viaggi", paginaPratico)));
}
function paginaMedico(v) {
  const testo = v ? `Buongiorno dottore, ho letto che per ${profilo.malattia} l'Agenzia europea per i medicinali ha autorizzato una cura nuova a ${meseAnno(v.date.europa)} (codice EMA ${v.codice}). Possiamo parlarne alla prossima visita? Grazie.`
    : `Buongiorno dottore, vorrei parlare alla prossima visita di: ${C.intanto.domande.join(" ")}`;
  pagina("Con il tuo medico",
    v?.italia === "no" ? el("p", { class: "frase", style: "text-align:left" }, "Quando una cura è approvata in Europa ma non ancora in Italia, la legge prevede alcune strade. Le chiede sempre il medico:") : el("p", { class: "frase", style: "text-align:left" }, C.intanto.testo),
    v?.italia === "no" ? el("ul", { class: "lista" },
      el("li", {}, "① ", el("span", {}, el("b", {}, "Legge 648/96: "), "il Servizio sanitario può pagarla quando non ci sono alternative valide.")),
      el("li", {}, "② ", el("span", {}, el("b", {}, "Fondo AIFA: "), "per malattie rare e cure non ancora disponibili.")),
      el("li", {}, "③ ", el("span", {}, el("b", {}, "Uso compassionevole: "), "il produttore la fornisce gratis, con il parere del comitato etico."))) :
      el("ul", { class: "lista" }, ...C.intanto.domande.map((d) => el("li", {}, "• ", d))),
    v?.italia === "no" ? el("p", { class: "piccolo", style: "text-align:left" }, "Fonte: AIFA, «Accesso precoce e uso off-label».") : null,
    el("button", { class: "bottone principale", onclick: () => condividi(testo) }, "Manda al tuo medico"));
}
function paginaPratico() {
  const spunte = ricorda.leggi("tappa.spunte", []);
  const cose = ["L'elenco dei farmaci che prendi, anche integratori", "Gli ultimi esami, i referti e le lettere di dimissione", "La tessera sanitaria e, se ce l'hai, il codice di esenzione", "Il piano terapeutico, se un farmaco lo richiede"];
  const lontano = ["Mi serve la prescrizione del mio medico per curarmi in un'altra regione?", "La mia Regione o la mia ASL rimborsa viaggio e alloggio?", "Vicino all'ospedale ci sono case di accoglienza per pazienti e familiari?", "Alcuni controlli posso farli vicino a casa?"];
  const data = el("input", { type: "date", class: "vetro", id: "scadenza", min: new Date().toISOString().slice(0, 10) });
  pagina("Il lato pratico",
    el("h3", {}, "Da portare alla visita"),
    el("ul", { class: "lista" }, ...cose.map((c, i) => el("li", {}, el("input", { type: "checkbox", id: `c${i}`, checked: spunte.includes(i),
      onchange: (e) => { const s = new Set(ricorda.leggi("tappa.spunte", [])); e.target.checked ? s.add(i) : s.delete(i); ricorda.scrivi("tappa.spunte", [...s]); } }), el("label", { for: `c${i}` }, c)))),
    el("h3", {}, "Rinnovi"),
    el("p", {}, "Il piano terapeutico di alcuni farmaci e certe esenzioni dal ticket scadono. Scrivi la data che trovi sul foglio: ti preparo un promemoria per il calendario, un mese prima."),
    el("label", { for: "scadenza", class: "etichetta" }, "Scade il"), data,
    el("button", { class: "bottone", style: "margin-top:10px", onclick: () => promemoria(data.value) }, "Aggiungi al calendario"),
    el("h3", {}, "Se ti curi lontano da casa"),
    el("p", { class: "piccolo", style: "text-align:left" }, "Le regole cambiano da Regione a Regione: chiedi al tuo medico, alla tua ASL o al centro."),
    el("ul", { class: "lista" }, ...lontano.map((d) => el("li", {}, "• ", d))),
    el("button", { class: "bottone", onclick: () => condividi(["Da portare:", ...cose, "", "Domande:", ...lontano].join("\n")) }, "Condividi la lista"));
}
function promemoria(scadenza) {
  if (!scadenza) { $("#scadenza").focus(); return; }
  const d = new Date(scadenza); d.setDate(d.getDate() - 30); if (d < new Date()) d.setTime(Date.now() + 86400000);
  const g = d.toISOString().slice(0, 10).replaceAll("-", "");
  const ics = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Tappa//IT", "BEGIN:VEVENT", `UID:tappa-${Date.now()}@tappa`, `DTSTAMP:${new Date().toISOString().replace(/[-:]/g, "").slice(0, 15)}Z`,
    `DTSTART;VALUE=DATE:${g}`, "SUMMARY:Tappa: un rinnovo si avvicina", "DESCRIPTION:Tra un mese scade il foglio che hai indicato. Chiedi al tuo medico come rinnovarlo.",
    "BEGIN:VALARM", "TRIGGER:PT9H", "ACTION:DISPLAY", "DESCRIPTION:Un rinnovo si avvicina", "END:VALARM", "END:VEVENT", "END:VCALENDAR"].join("\r\n");
  const a = el("a", { href: URL.createObjectURL(new Blob([ics], { type: "text/calendar" })), download: "tappa-rinnovo.ics" }); a.click();
}
$("#apri-intanto").addEventListener("click", () => { menuIntanto(); dlg.showModal(); });

// ───────────────────────── Domande: the same router as the apps (guards first, then pharmacies, registry search, knowledge)
function instrada(domanda) {
  const d = normalizza(domanda);
  for (const g of C.guardie) if (new RegExp(g.schema).test(d)) return { tipo: "guardia", g };
  if (new RegExp(C.farmacie.schema).test(d)) return { tipo: "farmacie" };
  if (new RegExp(C.ricerca.schema).test(d)) return { tipo: "ricerca" };
  let migliore = null, punti = 0;
  for (const v of C.conoscenza) { const p = v.parole.filter((k) => d.includes(normalizza(k))).length; if (p > punti) { migliore = v; punti = p; } }
  return migliore ? { tipo: "conoscenza", v: migliore } : { tipo: "nonSo" };
}
const contenitore = $("#domande-contenuto");
let chieste = [];
function benvenutoDomande() {
  const volto = el("div", { class: "volto medio", "data-volto": "felice", "aria-hidden": "true" });
  const prime = C.suggerimenti.slice(0, 2), altre = C.suggerimenti.slice(2);
  const altreBox = el("div", { class: "tessere", hidden: true }, ...altre.map((s) => el("button", { class: "domanda-grande vetro", onclick: () => chiedi(s) }, s)));
  contenitore.replaceChildren(volto, el("h2", { class: "grande-titolo" }, "Cosa vuoi sapere?"),
    el("p", { class: "frase piccola" }, "Tocca una domanda, oppure scrivila qui sotto."),
    el("div", { class: "tessere" },
      profilo?.malattia ? el("button", { class: "domanda-grande principale vetro", onclick: () => chiedi(`C'è una cura per ${profilo.malattia}?`) }, `Cerca studi su ${profilo.malattia}`) : null,
      ...prime.map((s) => el("button", { class: "domanda-grande vetro", onclick: () => chiedi(s) }, s))),
    altreBox, altre.length ? el("button", { class: "link", onclick: (e) => { altreBox.hidden = !altreBox.hidden; e.target.textContent = altreBox.hidden ? "Altre domande" : "Meno domande"; } }, "Altre domande") : null,
    el("p", { class: "piccolo" }, "Risposte dalle fonti ufficiali."));
  avviaVolto(volto);
}
async function chiedi(domanda) {
  domanda = domanda.trim(); if (!domanda) return;
  chieste.push(domanda);
  const volto = el("div", { class: "volto piccolino", "data-volto": "pensa", "aria-hidden": "true" });
  const scheda = el("div", { class: "scheda vetro" }, el("span", { class: "pensa" }, "Ci penso…"));
  contenitore.replaceChildren(
    el("div", { class: "chiesto" }, el("small", {}, "Hai chiesto"), el("b", {}, domanda)),
    el("div", { class: "risposta" }, volto, scheda));
  avviaVolto(volto);
  const r = instrada(domanda);
  await new Promise((ok) => setTimeout(ok, fermo ? 0 : 600));
  const parti = await risposta(r, domanda);
  scheda.replaceChildren(...parti);
  umore(volto, "felice");
  const prossime = C.suggerimenti.filter((s) => !chieste.includes(s)).slice(0, 2);
  if (prossime.length) contenitore.append(el("h3", { style: "width:100%;margin:8px 0 0" }, "Fai un'altra domanda"),
    el("div", { class: "tessere" }, ...prossime.map((s) => el("button", { class: "domanda-grande vetro", onclick: () => chiedi(s) }, s))));
  scrollTo({ top: 0, behavior: fermo ? "auto" : "smooth" });
}
async function risposta(r, domanda) {
  if (r.tipo === "guardia") {
    const g = r.g, out = [el("p", { style: "margin:0" }, g.risposta)];
    if (g.azione === "chiama112") out.push(el("a", { class: "bottone principale", href: "tel:112" }, "Chiama il 112"));
    if (g.azione === "segnalaAifa") out.push(el("a", { class: "bottone", href: g.fonte?.url ?? "https://www.aifa.gov.it/contrasto-al-crimine-farmaceutico", target: "_blank", rel: "noopener" }, "Segnala ad AIFA"));
    if (g.azione === "domandaMedico") out.push(el("span", { class: "fonte" }, "Domanda da portare al medico"));
    return out;
  }
  if (r.tipo === "conoscenza") return [el("p", { style: "margin:0" }, r.v.risposta), r.v.fonte ? el("span", { class: "fonte" }, `Fonte: ${r.v.fonte.nome}`) : null];
  if (r.tipo === "farmacie") return farmacie(domanda);
  if (r.tipo === "ricerca") {
    const trovato = dalDizionario(domanda) ?? (profilo?.inglese ? [profilo.malattia, profilo.inglese] : null);
    if (!trovato) return [el("p", { style: "margin:0" }, C.ricerca.nonCapito ?? "Per quale malattia? Scrivila con parole semplici.")];
    const [it, en] = trovato;
    try {
      const studi = await studiItalia(en);
      const testo = studi.length ? C.ricerca.italia.replace("{n}", studi.length).replace("{condizione}", it) : C.ricerca.nessuno.replace("{condizione}", it);
      return [el("p", { style: "margin:0" }, testo, " ", C.ricerca.chiusura),
        el("button", { class: "bottone principale", onclick: () => { vai("studi"); cercaStudi(it); } }, "Vedi dove si studia"),
        el("span", { class: "fonte" }, "Fonte: ClinicalTrials.gov")];
    } catch { return [el("p", { style: "margin:0" }, C.ricerca.errore)]; }
  }
  return [el("p", { style: "margin:0" }, C.nonSo)];
}
const F = C.farmacie;
const km = (a, b, c, d) => { const r = Math.PI / 180, x = Math.sin((c - a) * r / 2) ** 2 + Math.cos(a * r) * Math.cos(c * r) * Math.sin((d - b) * r / 2) ** 2; return 12742 * Math.asin(Math.sqrt(x)); };
const minuti = (k) => Math.max(1, Math.round(k * 1.25 / 4.5 * 60));
const distanza = (k) => k < 1 ? `${Math.round(k * 1000 / 10) * 10} m` : `${k.toFixed(1).replace(".", ",")} km`;
async function farmacie(domanda) {
  farmacieDati ??= await carica("farmacie.json");
  const D = farmacieDati, comuni = new Map(D.comuni.map((c, i) => [normalizza(c), i]));
  const parole = normalizza(domanda).split(" ");
  let citta = null;
  for (let i = 0; i < parole.length && !citta; i++) {
    if (!F.preposizioni.includes(parole[i])) continue;
    for (let n = Math.min(5, parole.length - i - 1); n >= 1; n--) { const nome = parole.slice(i + 1, i + 1 + n).join(" "); if (comuni.has(nome) && !F.nonComuni.includes(nome)) { citta = comuni.get(nome); break; } }
  }
  const riga = (f, k) => el("a", { class: "bottone", style: "justify-content:flex-start;text-align:left;font-weight:500", target: "_blank", rel: "noopener",
    href: f[2] ? `https://www.openstreetmap.org/?mlat=${f[2]}&mlon=${f[3]}#map=18/${f[2]}/${f[3]}` : `https://www.openstreetmap.org/search?query=${encodeURIComponent(f[0] + " " + D.comuni[f[1]])}` },
    `Farmacia · ${f[0]}, ${D.comuni[f[1]]}${k != null ? ` · ${distanza(k)}${k <= F.aPiediKm ? `, ${minuti(k)} min a piedi` : ""}` : ""}`);
  if (citta != null) {
    const qui = D.farmacie.filter((f) => f[1] === citta).slice(0, F.quante);
    return [el("p", { style: "margin:0" }, `Ecco alcune farmacie a ${D.comuni[citta]}.`), ...qui.map((f) => riga(f)), el("p", { class: "piccolo", style: "text-align:left" }, F.chiusura)];
  }
  const pos = await new Promise((ok) => navigator.geolocation ? navigator.geolocation.getCurrentPosition((p) => ok(p.coords), () => ok(null), { timeout: 8000 }) : ok(null));
  if (!pos) return [el("p", { style: "margin:0" }, F.chiediLuogo ?? "Dimmi in che città sei, per esempio «farmacie a Bologna».")];
  const v = D.farmacie.filter((f) => f[2]).map((f) => [f, km(pos.latitude, pos.longitude, f[2], f[3])]).filter(([, k]) => k <= F.raggioKm).sort((a, b) => a[1] - b[1]).slice(0, F.quante);
  if (!v.length) return [el("p", { style: "margin:0" }, F.nessunaVicina)];
  return [el("p", { style: "margin:0" }, `La farmacia più vicina è a ${distanza(v[0][1])}. Qui sotto le ${v.length} più vicine a te.`), ...v.map(([f, k]) => riga(f, k)),
    el("p", { class: "piccolo", style: "text-align:left" }, F.privacy + " " + F.chiusura)];
}
$("#domande-form").addEventListener("submit", (e) => { e.preventDefault(); const i = $("#domanda"); chiedi(i.value); i.value = ""; });

// ───────────────────────── Studi: live from ClinicalTrials.gov (studies recruiting in Italy), grouped by town
const CITTA_IT = { milan: "Milano", rome: "Roma", naples: "Napoli", florence: "Firenze", turin: "Torino", genoa: "Genova", padua: "Padova", venice: "Venezia", mantua: "Mantova" };
const FASI = { "1": "Fase 1: si prova per la prima volta su poche persone, per capire sicurezza e dose.", "1-2": "Fasi 1 e 2: sicurezza, dose e se la cura funziona.",
  "2": "Fase 2: si verifica se la cura funziona.", "2-3": "Fasi 2 e 3: se funziona, a confronto con la cura standard.",
  "3": "Fase 3: si confronta con la cura standard su molte persone.", "4": "Fase 4: già approvata, si studia nell'uso di tutti i giorni.", altro: "Studio osservazionale o su un intervento." };
function fase(testo) { const t = String(testo ?? "").toUpperCase();
  if (/PHASE1.*PHASE2/.test(t)) return "1-2"; if (/PHASE2.*PHASE3/.test(t)) return "2-3"; if (/PHASE4/.test(t)) return "4"; if (/PHASE3/.test(t)) return "3"; if (/PHASE2/.test(t)) return "2"; if (/PHASE1/.test(t)) return "1"; return "altro"; }
async function studiItalia(inglese) {
  const u = new URL("https://clinicaltrials.gov/api/v2/studies");
  u.search = new URLSearchParams({ "query.cond": inglese, "query.locn": "Italy", "filter.overallStatus": "RECRUITING,NOT_YET_RECRUITING", pageSize: "200",
    fields: "NCTId,Phase,MinimumAge,MaximumAge,LocationCity,LocationCountry,LocationStatus" });
  const j = await (await fetch(u)).json();
  return (j.studies ?? []).map((s) => { const p = s.protocolSection;
    const citta = (p.contactsLocationsModule?.locations ?? []).filter((l) => l.country === "Italy").map((l) => { const c = (l.city ?? "").trim(); return CITTA_IT[c.toLowerCase()] ?? c; });
    return { id: p.identificationModule.nctId, fase: fase((p.designModule?.phases ?? []).join(" ")), min: p.eligibilityModule?.minimumAge, max: p.eligibilityModule?.maximumAge, citta: [...new Set(citta)] };
  }).filter((s) => s.citta.length);
}
async function cercaStudi(testo) {
  $("#studi-malattia").value = testo;
  const esito = $("#studi-esito");
  const trovato = dalDizionario(testo) ?? (profilo && normalizza(testo) === normalizza(profilo.malattia) && profilo.inglese ? [profilo.malattia, profilo.inglese] : null);
  if (!trovato) { esito.replaceChildren(el("p", { class: "frase piccola" }, "Non conosco ancora questo nome. Prova con un nome più semplice, per esempio «tumore al seno» o «Parkinson».")); return; }
  const [it, en] = trovato;
  esito.replaceChildren(el("p", { class: "frase piccola pensa" }, `Cerco dove si studia «${it}»…`));
  try {
    const studi = await studiItalia(en);
    if (!studi.length) { esito.replaceChildren(el("p", { class: "frase" }, C.ricerca.nessuno.replace("{condizione}", it))); return; }
    const perCitta = new Map();
    for (const s of studi) for (const c of s.citta) perCitta.set(c, [...(perCitta.get(c) ?? []), s]);
    const ordinate = [...perCitta].sort((a, b) => b[1].length - a[1].length);
    esito.replaceChildren(el("p", { class: "frase" }, `${studi.length} studi aperti in Italia su «${it}», in ${ordinate.length} città.`),
      ...ordinate.slice(0, 25).map(([citta, lista]) => el("details", { class: "citta vetro" },
        el("summary", {}, el("span", {}, citta), el("span", { class: "piccolo" }, `${lista.length} ${lista.length === 1 ? "studio" : "studi"}`)),
        ...lista.slice(0, 12).map((s) => el("div", { class: "studio" }, el("b", {}, `ClinicalTrials.gov · ${s.id}`), el("div", {}, FASI[s.fase]),
          s.min || s.max ? el("div", { class: "piccolo", style: "text-align:left" }, `Età: ${s.min ? "da " + s.min.replace("Years", "anni") : ""}${s.max ? " fino a " + s.max.replace("Years", "anni") : ""}`) : null,
          el("button", { class: "link", onclick: () => condividi(`Buongiorno dottore, ho visto nel registro pubblico ClinicalTrials.gov lo studio ${s.id} su ${it}, con un centro a ${citta}. Possiamo parlarne? Grazie.`) }, "Manda al tuo medico"))))),
      el("p", { class: "piccolo" }, "Fonte: ClinicalTrials.gov. Se uno studio fa per te lo decide il tuo medico, insieme al centro dello studio."));
  } catch { esito.replaceChildren(el("p", { class: "frase" }, C.ricerca.errore)); }
}
$("#studi-form").addEventListener("submit", (e) => { e.preventDefault(); cercaStudi($("#studi-malattia").value); });

// ───────────────────────── Respira
let fraseTimer;
function apriRespira() {
  $("#schermo-respira").hidden = false; document.body.classList.add("in-respira");
  avviaVolto($("#schermo-respira .volto")); ridisegna();
  const r = $("#respiro"); let prima = null;
  const giro = () => { const dentro = staInspirando(tempo()); if (dentro !== prima) { r.style.opacity = 0; setTimeout(() => { r.textContent = dentro ? "Inspira…" : "Espira…"; r.style.opacity = 1; }, fermo ? 0 : 500); prima = dentro; } };
  if (fermo) r.textContent = "Inspira per 4 secondi, espira per 6."; else { giro(); fraseTimer = setInterval(giro, 250); }
  $("#chiudi-respira").focus();
}
function chiudiRespira() { $("#schermo-respira").hidden = true; document.body.classList.remove("in-respira"); clearInterval(fraseTimer); $("#apri-respira").focus(); }
$("#apri-respira").addEventListener("click", apriRespira);
$("#chiudi-respira").addEventListener("click", chiudiRespira);
addEventListener("keydown", (e) => { if (e.key === "Escape" && !$("#schermo-respira").hidden) chiudiRespira(); });
$("#mostra-aiuto").addEventListener("click", (e) => { $("#aiuto-numeri").hidden = false; e.target.hidden = true; });

// ───────────────────────── tabs
function vai(nome) {
  for (const s of ["cura", "domande", "studi"]) $(`#schermo-${s}`).hidden = s !== nome;
  document.querySelectorAll(".schede button").forEach((b) => b.toggleAttribute("aria-current", b.dataset.scheda === nome) || b.dataset.scheda === nome && b.setAttribute("aria-current", "page"));
  if (nome === "domande" && !chieste.length) benvenutoDomande();
  if (nome === "studi" && !$("#studi-malattia").value && profilo?.malattia) cercaStudi(profilo.malattia);
  document.querySelectorAll(`#schermo-${nome} .entrata`).forEach((x, i) => { x.style.animationDelay = `${i * 0.1}s`; });
  ridisegna(); scrollTo(0, 0);
}
document.querySelectorAll(".schede button").forEach((b) => b.addEventListener("click", () => vai(b.dataset.scheda)));

// ───────────────────────── welcome (first visit): the illness and, if wanted, the region. Stays on this device.
async function suggerisci() {
  suggerimenti ??= await carica("suggerimenti.json");
  const opzioni = suggerimenti.voci.slice(0, 400).map((v) => el("option", { value: v[0] }));
  $("#b-suggerimenti").replaceChildren(...opzioni.map((o) => o.cloneNode()));
  $("#studi-suggerimenti").replaceChildren(...opzioni);
}
const REGIONI = ["Abruzzo", "Basilicata", "Calabria", "Campania", "Emilia-Romagna", "Friuli-Venezia Giulia", "Lazio", "Liguria", "Lombardia", "Marche", "Molise", "Piemonte", "Puglia", "Sardegna", "Sicilia", "Toscana", "Trentino-Alto Adige", "Umbria", "Valle d'Aosta", "Veneto"];
$("#b-regione").append(...REGIONI.map((r) => el("option", { value: r }, r)));
$("#benvenuto-form").addEventListener("submit", (e) => {
  e.preventDefault();
  const scritto = $("#b-malattia").value.trim();
  const voce = suggerimenti?.voci.find((v) => normalizza(v[0]) === normalizza(scritto));
  const d = dalDizionario(scritto);
  profilo = { malattia: scritto || null, inglese: voce?.[1] ?? d?.[1] ?? null, regione: $("#b-regione").value || null };
  ricorda.scrivi("tappa.profilo", profilo);
  $("#benvenuto").close(); mostraCura(); vai("cura");
});
$("#b-salta").addEventListener("click", () => { profilo = { malattia: null }; ricorda.scrivi("tappa.profilo", profilo); $("#benvenuto").close(); mostraCura(); });

// demo: ?malattia=tumore%20al%20pancreas sets the profile, like the apps' -profiloMalattia
const qs = new URLSearchParams(location.search);
if (qs.get("malattia")) { const d = dalDizionario(qs.get("malattia")); profilo = { malattia: qs.get("malattia"), inglese: d?.[1] ?? null }; ricorda.scrivi("tappa.profilo", profilo); }
mostraCura();
vai(qs.get("scheda") ?? "cura");
suggerisci();
if (!profilo) { $("#benvenuto").showModal(); avviaVolto($("#benvenuto .volto")); }
