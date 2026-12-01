import SwiftUI
import WidgetKit

/// The home's first card, built from the onboarding:
/// 1. «Dove si studia»: Tappa on a four-step road (nel mondo, in Europa, in Italia, vicino a te), computed from the
///    SAME search as «Studi sulla mappa» (CTIS and ClinicalTrials.gov, studies looking for patients), so the home and the
///    map always agree: studies only in France → «In Europa», never «Italia». No link to a study;
/// 2. «Dove ci si cura in Italia»: which specialty usually follows the illness and how many hospitals have that ward,
///    in the person's region and in which towns (Ministry of Health open data). No hospital and no therapy is named.
/// Always «decide il tuo medico». Only the illness's name leaves the phone, for the registry search.
struct PerTeCard: View {
    @EnvironmentObject private var profili: ProfiloStore
    @EnvironmentObject private var mappa: MappaStudi
    @State private var dove: EsitoDove?
    @State private var errore = false
    @State private var carica = false
    @State private var mostraGuida = false
    private var c: Contenuti { Contenuti.shared }
    private var t: PerTeTesti { Contenuti.shared.onboarding.perTe }

    var body: some View {
        let p = profili.profilo
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                MascotteView(umore: .festa).frame(width: 48, height: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(t.titoli[min(max(p.perChi, 0), t.titoli.count - 1)]).font(.caption.bold()).foregroundStyle(Color.tappaCorpo)
                    Text(p.malattia ?? "Studi clinici aperti").font(.title2.bold())
                    if let regione = p.regione { Text(regione).font(.subheadline).foregroundStyle(.secondary) }
                }
            }
            if let malattia = p.malattia {
                let d = c.doveSiStudia
                Text(d.titolo.replacingOccurrences(of: "{malattia}", with: malattia)).font(.headline)
                if carica {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(d.cerca.replacingOccurrences(of: "{malattia}", with: malattia)).font(.body)
                    }
                } else if errore {
                    Text(d.errore).font(.body)
                } else if let dove {
                    if dove.livello > 0 {
                        PassiBar(passi: DoveSiStudia.passi(d), attuale: dove.livello - 1, mascotte: 40)
                    }
                    Text(d.titoli[dove.livello]).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                    Text(dove.testo).font(.body).fixedSize(horizontal: false, vertical: true)
                    Text(dove.conteggio).font(.caption).foregroundStyle(.secondary)
                    Button {
                        mappa.cerca(malattia)
                        mappa.apri = true
                    } label: {
                        Label(c.mappa.vediMappa, systemImage: "map.fill").frame(maxWidth: .infinity).padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)
                    .tint(.tappaCorpo)
                    Label(d.medico, systemImage: "stethoscope").font(.footnote).foregroundStyle(.secondary)
                    Button { mostraGuida = true } label: {
                        Label(c.widget.apri, systemImage: "square.grid.2x2").frame(maxWidth: .infinity).padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)
                    .tint(.tappaCorpo)
                    .sheet(isPresented: $mostraGuida) { GuidaWidget(stato: StatoWidget.carica()) }
                }

                Divider().padding(.vertical, 2)
                Text(c.trattamenti.titolo).font(.headline)
                ForEach(Array(Trattamenti.righe(termine: p.malattiaInglese, malattia: malattia, testi: c.trattamenti).enumerated()), id: \.offset) { _, riga in
                    Text(riga).font(.body).fixedSize(horizontal: false, vertical: true)
                }
                Text(c.trattamenti.limite).font(.caption).foregroundStyle(.secondary)
                ForEach(c.trattamenti.fonti, id: \.url) { fonte in Text("Fonte: \(fonte.nome)").font(.caption).foregroundStyle(.secondary) }

                Divider().padding(.vertical, 2)
                Text(c.dove.titolo).font(.headline)
                if let reparti = Reparti.shared {
                    ForEach(Array(reparti.righe(malattia: malattia, regione: p.regione, testi: c.dove, regole: c.specialita).enumerated()), id: \.offset) { _, riga in
                        Text(riga).font(.body).fixedSize(horizontal: false, vertical: true)
                    }
                    Text("Fonte: \(c.dove.fonte.nome)").font(.caption).foregroundStyle(.secondary)
                }
                Label(c.dove.medico, systemImage: "stethoscope").font(.footnote.bold()).foregroundStyle(Color.tappaCorpo)
            } else {
                Text(t.senzaMalattia).font(.body)
                Button(t.aggiungi) { profili.rifai() }.buttonStyle(.borderedProminent).tint(.tappaCorpo)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.tappaCorpo.opacity(0.10)))
        .task(id: p) { await cerca(p) }
    }

    /// The English term from the profile, the on-device model or the dictionary (then saved in the profile); failing
    /// those, the name as typed. Then the map's own search, so the home and the map show the same places.
    private func cerca(_ p: Profilo) async {
        guard let malattia = p.malattia else { dove = nil; return }
        carica = true
        defer { carica = false }
        errore = false
        var termine = p.malattiaInglese
        if termine == nil {
            let dalModello = await ModelloSulTelefono.capisci(domanda: c.ai.prefissoMalattia + malattia)?.inglese
            if let inglese = dalModello.flatMap({ $0.isEmpty ? nil : $0 }) ?? c.dalDizionario(malattia)?.1 {
                var aggiornato = p
                aggiornato.malattiaInglese = inglese
                profili.salva(aggiornato)      // the card's task runs again with the new profile
                return
            }
            termine = OnboardingView.soloNome(malattia)
        }
        let esito = await StudiMappa.cerca(termine ?? malattia, soloAperti: true, testi: c.mappa)
        if esito.errori == 2 { errore = true; return }
        let regione = Regioni.tutte.first { $0.nome == p.regione }
        let calcolato = DoveSiStudia.calcola(esito, malattia: malattia, regione: regione, limiteKm: p.limiteKm, testi: c.doveSiStudia)
        dove = calcolato
        // The home-screen widget shows the same answer: saved on the phone (App Group), then the widget is refreshed.
        StatoWidget(malattia: malattia, livello: calcolato.livello, titolo: c.doveSiStudia.titoli[calcolato.livello],
                    frase: calcolato.testo, aggiornato: .now).salva()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

struct EsitoDove: Equatable {
    /// 0 none, 1 world, 2 Europe, 3 Italy, 4 near the person (within the distance chosen in the onboarding).
    let livello: Int
    let testo: String
    let conteggio: String
}

/// Same algorithm as `livello()` in shared/test/contenuti.test.js and DoveSiStudia.kt.
enum DoveSiStudia {
    static func passi(_ t: DoveSiStudiaTesti) -> [PassoInfo] { DoveSiStudiaPassi.passi(t) }

    static func calcola(_ e: EsitoMappa, malattia: String, regione: Regioni.Regione?, limiteKm: Int?, testi t: DoveSiStudiaTesti) -> EsitoDove {
        let europei = Set(t.europa.compactMap { Luoghi.shared.paesi[$0]?.0 })
        var livello = 0
        var valori = ["malattia": malattia]
        let italia = e.luoghi.filter { $0.paese == "Italia" }
        if !italia.isEmpty {
            livello = 3
            let citta = italia.filter { !$0.tuttoIlPaese }.sorted { $0.studi.count > $1.studi.count }.prefix(3).map(\.nome)
            valori["luoghi"] = citta.isEmpty ? "Italia" : citta.joined(separator: ", ")
            if let r = regione, let limite = limiteKm,
               // Only real towns: a whole-country dot (a CTIS site whose town is unknown) is never «vicino a te».
               let v = italia.filter({ !$0.tuttoIlPaese }).map({ ($0, Registro.distanza(r.lat, r.lon, $0.lat, $0.lon)) }).min(by: { $0.1 < $1.1 }), v.1 <= limite {
                livello = 4
                valori["luogo"] = v.0.nome
                valori["km"] = "\(v.1)"
            }
        } else if !e.luoghi.isEmpty {
            var perPaese: [String: Int] = [:]
            for l in e.luoghi { perPaese[l.paese, default: 0] += l.studi.count }
            let ordinati = perPaese.sorted { $0.value > $1.value }.map(\.key)
            let inEuropa = ordinati.filter { europei.contains($0) }
            livello = inEuropa.isEmpty ? 1 : 2
            valori["paesi"] = (inEuropa.isEmpty ? ordinati : inEuropa).prefix(4).joined(separator: ", ")
        }
        let testo = valori.reduce(t.frasi[livello]) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
        let conteggio = t.conteggio.replacingOccurrences(of: "{studi}", with: "\(e.studi)").replacingOccurrences(of: "{centri}", with: "\(e.centri)")
        return EsitoDove(livello: livello, testo: testo, conteggio: conteggio)
    }
}
