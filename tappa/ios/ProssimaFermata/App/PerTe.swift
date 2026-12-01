import SwiftUI

/// The home's first card, built from the onboarding:
/// 1. the open studies on the person's illness, nearest first, within the distance they chose (public trial registry);
/// 2. «Dove ci si cura in Italia»: which specialty usually follows the illness and how many hospitals have that ward,
///    in the person's region and in which towns (Ministry of Health open data). No hospital and no therapy is named.
/// Always «decide il tuo medico». Only the illness's name leaves the phone, for the registry search.
struct PerTeCard: View {
    @EnvironmentObject private var profili: ProfiloStore
    @State private var stato: String?
    @State private var siti: [SitoStudio] = []
    @State private var carica = false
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
                Text("Studi clinici aperti").font(.headline)
                if carica {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(t.cerca.replacingOccurrences(of: "{malattia}", with: malattia)).font(.body)
                    }
                } else if let stato {
                    Text(stato).font(.body).fixedSize(horizontal: false, vertical: true)
                }
                ForEach(siti) { sito in RigaSito(sito: sito) }

                Divider().padding(.vertical, 2)
                Text(c.trattamenti.titolo).font(.headline)
                ForEach(Array(Trattamenti.righe(termine: p.malattiaInglese, malattia: malattia, testi: c.trattamenti).enumerated()), id: \.offset) { _, riga in
                    Text(riga).font(.body).fixedSize(horizontal: false, vertical: true)
                }
                Text(c.trattamenti.limite).font(.caption).foregroundStyle(.secondary)
                ForEach(c.trattamenti.fonti, id: \.url) { fonte in
                    if let url = URL(string: fonte.url) { Link("Fonte: \(fonte.nome)", destination: url).font(.caption) }
                }

                Divider().padding(.vertical, 2)
                Text(c.dove.titolo).font(.headline)
                if let reparti = Reparti.shared {
                    ForEach(Array(reparti.righe(malattia: malattia, regione: p.regione, testi: c.dove, regole: c.specialita).enumerated()), id: \.offset) { _, riga in
                        Text(riga).font(.body).fixedSize(horizontal: false, vertical: true)
                    }
                    if let url = URL(string: c.dove.fonte.url) {
                        Link("Fonte: \(c.dove.fonte.nome)", destination: url).font(.caption)
                    }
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

    /// The registry is searched with the English term from the on-device model or the dictionary; failing both, with
    /// the name as typed (gene names and acronyms are the same in every language). Zero results is an answer, not an
    /// error: «errore» only when the network or the registry fails.
    private func cerca(_ p: Profilo) async {
        guard let malattia = p.malattia else { stato = nil; siti = []; return }
        carica = true
        defer { carica = false }
        var termine = p.malattiaInglese
        if termine == nil {
            let dalModello = await ModelloSulTelefono.capisci(domanda: c.ai.prefissoMalattia + malattia)?.inglese
            if let inglese = dalModello.flatMap({ $0.isEmpty ? nil : $0 }) ?? c.dalDizionario(malattia)?.1 {
                var aggiornato = p
                aggiornato.malattiaInglese = inglese
                profili.salva(aggiornato)      // the card's task runs again with the new profile
                return
            }
        }
        let regione = Regioni.tutte.first { $0.nome == p.regione }
        do {
            let cercato = termine ?? malattia
            var esito = try await Registro.cerca(cercato, campo: "query.cond", da: regione)
            if esito.totale == 0 { esito = try await Registro.cerca(cercato, campo: "query.term", da: regione) }
            if termine == nil, esito.totale > 0 {
                termine = malattia
                var aggiornato = p
                aggiornato.malattiaInglese = malattia
                profili.salva(aggiornato)
            }
            mostra(esito, malattia: malattia, profilo: p)
        } catch {
            stato = c.ricerca.errore
            siti = []
        }
    }

    private func mostra(_ esito: EsitoRegistro, malattia: String, profilo p: Profilo) {
        var scelti = esito.siti.filter { !p.soloItalia || $0.inItalia }
        if let limite = p.limiteKm { scelti = scelti.filter { ($0.km ?? Int.max) <= limite } }
        var righe: [String] = []
        if esito.totale == 0 {
            righe.append(t.nessuno.replacingOccurrences(of: "{malattia}", with: malattia))
        } else if esito.studiItalia > 0 {
            righe.append(t.trovati.replacingOccurrences(of: "{n}", with: "\(esito.studiItalia)").replacingOccurrences(of: "{malattia}", with: malattia))
            if p.limiteKm != nil { righe.append(t.entro.replacingOccurrences(of: "{n}", with: "\(scelti.count)")) }
        } else {
            let paesi = esito.paesi.prefix(4).map { "\($0.nome) (\($0.studi))" }.joined(separator: ", ")
            righe.append(t.nessunoItalia.replacingOccurrences(of: "{malattia}", with: malattia).replacingOccurrences(of: "{paesi}", with: paesi))
        }
        let mostrati = scelti.isEmpty && !p.soloItalia ? esito.siti : scelti
        if let primo = mostrati.first ?? esito.siti.first, let km = primo.km, km < 10 {
            righe.append(t.vicinoZona.replacingOccurrences(of: "{luogo}", with: primo.citta))
        } else if let primo = mostrati.first ?? esito.siti.first, let km = primo.km {
            righe.append(t.vicino.replacingOccurrences(of: "{luogo}", with: "\(primo.citta), \(primo.paese)").replacingOccurrences(of: "{km}", with: "\(km)"))
        }
        stato = righe.joined(separator: " ")
        siti = Array(mostrati.prefix(3))
    }
}

private struct RigaSito: View {
    let sito: SitoStudio

    var body: some View {
        if let url = URL(string: "https://clinicaltrials.gov/study/\(sito.nct)") {
            Link(destination: url) {
                HStack(spacing: 10) {
                    Image(systemName: "mappin.circle.fill").font(.title2)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(sito.citta), \(sito.paese)").font(.subheadline.bold())
                        Text(sito.km.map { ($0 < 10 ? "nella tua zona" : "circa \($0) km") + " · \(sito.nct)" } ?? sito.nct).font(.caption)
                    }
                    Spacer()
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.systemBackground)))
            }
        }
    }
}
