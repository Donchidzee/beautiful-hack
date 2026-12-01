import SwiftUI

/// «Il viaggio delle cure»: the real journey of new treatments for the person's illness, from EMA and AIFA open data
/// (tappa/shared/viaggi.json, built by strumenti/viaggi.mjs). No medicine or company name ever: dates, steps, and the EMA
/// code so the doctor can find it. Never «fa per te»: only the doctor knows.
struct Viaggio: Decodable, Identifiable {
    struct Date3: Decodable { let valutazione: String?; let parere: String?; let europa: String }
    let aree: [String]
    let codice: String
    let date: Date3
    let percorsi: [String]
    let italia: String
    var id: String { codice }

    var mesiDallEuropa: Int { Viaggio.mesi(da: date.europa, a: .now) }
    /// «da poche settimane», «da 1 mese», «da 14 mesi»
    var daQuanto: String { mesiDallEuropa == 0 ? "poche settimane" : (mesiDallEuropa == 1 ? "1 mese" : "\(mesiDallEuropa) mesi") }
    static func giorno(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        return f.date(from: s)
    }
    static func mesi(da s: String, a fine: Date) -> Int {
        guard let d = giorno(s) else { return 0 }
        return max(0, Calendar.current.dateComponents([.month], from: d, to: fine).month ?? 0)
    }
    static func data(_ s: String?) -> String {
        guard let d = giorno(s) else { return "—" }
        return d.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "it_IT")))
    }
}

enum Viaggi {
    private struct File: Decodable { let aggiornato: String; let viaggi: [Viaggio] }
    private static let file: File? = {
        guard let url = Bundle.main.url(forResource: "viaggi", withExtension: "json"), let d = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(File.self, from: d)
    }()
    static var aggiornato: String { file?.aggiornato ?? "" }

    /// The registries' English name of the person's illness: from the onboarding, or from the shared dictionary.
    static func inglese(_ p: Profilo) -> String? {
        if let en = p.malattiaInglese, !en.isEmpty { return en }
        return p.malattia.flatMap { Contenuti.shared.dalDizionario($0)?.1 }
    }
    /// The most recent new treatment for the person's illness (the one the home and the Live Activity follow).
    static func recente(_ p: Profilo) -> Viaggio? { per(inglese(p)).first }
    /// Claudia's four steps: 0 studi, 1 Europa, 2 Italia (approved in Europe, not yet here), 3 disponibile.
    static func passo(_ v: Viaggio) -> Int { v.italia == "no" ? 2 : 3 }
    static func giorni(_ v: Viaggio) -> Int {
        guard let d = Viaggio.giorno(v.date.europa) else { return 0 }
        return max(0, Calendar.current.dateComponents([.day], from: d, to: .now).day ?? 0)
    }
    /// The home's time sentence, with real months.
    static func fraseTempo(_ v: Viaggio) -> String {
        return v.italia == "no"
            ? "L'Europa l'ha autorizzata \(v.daQuanto) fa. In Italia non è ancora arrivata."
            : "L'Europa l'ha autorizzata \(v.daQuanto) fa, ed è arrivata anche in Italia."
    }

    /// The illness in the registries' English («breast cancer») → EMA's therapeutic areas (MeSH: «breast neoplasms»).
    static func per(_ inglese: String?) -> [Viaggio] {
        guard let inglese, let file else { return [] }
        var testo = inglese.lowercased()
        for parola in ["cancer", "tumour", "tumor"] { testo = testo.replacingOccurrences(of: parola, with: "neoplasms") }
        let vuote: Set<String> = ["disease", "the", "and", "type", "of"]
        let separate: [String] = testo.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init)
        // Word stems: «prostate» finds «prostatic».
        let parole: [String] = separate.filter { $0.count > 2 && !vuote.contains($0) }
            .map { $0 == "neoplasms" ? $0 : String($0.prefix(6)) }
        guard !parole.isEmpty else { return [] }
        // «neoplasms» (from cancer/tumour) also matches how EMA names some cancers: «carcinoma, non-small-cell lung».
        let tumori = ["neoplasm", "carcinoma", "cancer", "tumo"]
        return file.viaggi.filter { v in v.aree.contains { area in
            parole.allSatisfy { p in p == "neoplasms" ? tumori.contains { area.contains($0) } : area.contains(p) } } }
    }
}

struct ViaggioView: View {
    @EnvironmentObject private var profili: ProfiloStore
    @EnvironmentObject private var mappa: MappaStudi
    @State private var respira = false
    @State private var pratico = false
    @State private var scelto: Viaggio?

    private var malattia: String { profili.profilo.malattia ?? "la tua malattia" }
    private var tutte: [Viaggio] { Viaggi.per(Viaggi.inglese(profili.profilo)) }
    private var recenti: [Viaggio] { tutte.filter { $0.mesiDallEuropa <= 60 } }

    var body: some View {
        NavigationStack {
            ZStack {
                CalmaSfondo()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        intestazione
                        if let v = scelto ?? recenti.first ?? tutte.first {
                            StradaReale(v: v)
                            mentreAspetti(v)
                            latoPratico
                            if recenti.count > 1 { altre }
                        } else {
                            vuoto
                            latoPratico
                        }
                        fonte
                    }
                    .padding(20)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { respira = true } label: { Label("Respira", systemImage: "wind") }
                        .tint(.white)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .fullScreenCover(isPresented: $respira) { RespiraView() }
            .sheet(isPresented: $pratico) { PraticoView() }
        }
    }

    private var intestazione: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Il viaggio delle cure").font(.largeTitle.bold()).foregroundStyle(.white)
            Text(riassunto).font(.title3).foregroundStyle(.white.opacity(0.92)).fixedSize(horizontal: false, vertical: true)
        }
    }
    private var riassunto: String {
        let n = recenti.count, inItalia = recenti.filter { $0.italia != "no" }.count
        if n == 0 { return tutte.isEmpty ? "Ti mostro, con le date vere, il viaggio delle cure nuove per \(malattia)." :
            "Per \(malattia), l'Europa non ha approvato cure nuove negli ultimi 5 anni. Ecco l'ultima." }
        let italia: String
        switch (n, inItalia) {
        case (1, 1): italia = "È già arrivata in Italia."
        case (1, _): italia = "In Italia non è ancora arrivata."
        case (_, 0): italia = "In Italia non ne è ancora arrivata nessuna."
        case (_, n): italia = "Sono tutte già arrivate in Italia."
        case (_, 1): italia = "Una è già arrivata in Italia."
        default: italia = "\(inItalia) sono già arrivate in Italia."
        }
        return "Per \(malattia), negli ultimi 5 anni l'Europa ha approvato \(n == 1 ? "una cura nuova" : "\(n) cure nuove"). \(italia)"
    }

    private func mentreAspetti(_ v: Viaggio) -> some View {
        Scheda {
            Text("Mentre aspetti").font(.title2.bold())
            Button {
                mappa.cerca(profili.profilo.malattia ?? "")
                mappa.apri = true
            } label: { Label("Vedi gli studi clinici aperti", systemImage: "map.fill").frame(maxWidth: .infinity, minHeight: 44) }
            .buttonStyle(.borderedProminent).tint(.tappaCorpo)
            if v.italia == "no" {
                Text("Se una cura è approvata in Europa ma non ancora in Italia, la legge prevede alcune strade. Le chiede sempre il medico:")
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(["Legge 648/96: il Servizio sanitario può pagare una cura quando non ci sono alternative valide",
                         "Fondo AIFA (il «5%»): per malattie rare e cure non ancora disponibili",
                         "Uso compassionevole: il produttore fornisce la cura gratis, con il parere del comitato etico"], id: \.self) {
                    Label($0, systemImage: "checkmark.circle").font(.callout).fixedSize(horizontal: false, vertical: true)
                }
                Text("Fonte: AIFA, «Accesso precoce e uso off-label».")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            ShareLink(item: messaggioMedico(v)) {
                Label("Manda al tuo medico", systemImage: "paperplane.fill").frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered).tint(.tappaCorpo)
            Text("Se una cura fa per te lo decide il tuo medico.").font(.footnote).foregroundStyle(.secondary)
        }
    }
    private func messaggioMedico(_ v: Viaggio) -> String {
        "Buongiorno dottore, ho visto che per \(malattia) l'Agenzia europea per i medicinali ha autorizzato una cura nuova a \(Viaggio.data(v.date.europa)) (codice EMA \(v.codice)). Possiamo parlarne alla prossima visita? Grazie."
    }

    private var latoPratico: some View {
        Button { pratico = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "folder.badge.gearshape").font(.title2).foregroundStyle(Color.tappaCorpo)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Il lato pratico").font(.headline).foregroundStyle(.primary)
                    Text("Carte, rinnovi e viaggi se ti curi lontano da casa").font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var altre: some View {
        Scheda {
            Text("Le altre cure nuove").font(.title3.bold())
            ForEach(recenti) { v in
                Button { withAnimation(.easeInOut) { scelto = v } } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Europa: \(Viaggio.data(v.date.europa))").font(.body.weight(.semibold))
                            Text(StatoItalia.testo(v.italia)).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: v.id == (scelto ?? recenti.first)?.id ? "largecircle.fill.circle" : "circle").foregroundStyle(Color.tappaCorpo)
                    }
                    .contentShape(Rectangle()).frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
    }
    private var vuoto: some View {
        Scheda {
            Text("Dimmi per quale malattia").font(.title3.bold())
            Text("Nelle domande iniziali scegli la malattia: Tappa ti mostrerà il viaggio vero delle cure nuove, dall'Europa all'Italia.")
        }
    }
    private var fonte: some View {
        Text("Fonti: Agenzia europea per i medicinali (EMA) e AIFA, dati aperti aggiornati al \(Viaggio.data(Viaggi.aggiornato)). Nessun nome di farmaco: il codice EMA serve al tuo medico.")
            .font(.footnote).foregroundStyle(.white.opacity(0.8)).fixedSize(horizontal: false, vertical: true)
    }
}

enum StatoItalia {
    static func testo(_ s: String) -> String {
        switch s {
        case "si": return "Autorizzata anche in Italia"
        case "ospedale": return "In Italia: solo in ospedale"
        default: return "Non ancora in Italia"
        }
    }
}

/// The road: four stops placed by real time. The longer the wait, the longer the road.
struct StradaReale: View {
    let v: Viaggio
    private struct Fermata: Identifiable { let id: String; let titolo: String; let quando: String; let fatto: Bool }

    private var fermate: [Fermata] {
        let it = v.italia != "no"
        return [
            Fermata(id: "parere", titolo: "Gli esperti europei dicono sì", quando: Viaggio.data(v.date.parere), fatto: v.date.parere != nil),
            Fermata(id: "europa", titolo: "Approvata in Europa", quando: Viaggio.data(v.date.europa), fatto: true),
            Fermata(id: "italia", titolo: StatoItalia.testo(v.italia), quando: it ? "Ha le confezioni autorizzate da AIFA" : "In attesa da \(v.daQuanto)", fatto: it),
            Fermata(id: "medico", titolo: "Dal tuo medico", quando: "Chiedi se fa per te e se il Servizio sanitario la paga", fatto: false),
        ]
    }
    private var attuale: Int { v.italia == "no" ? 2 : 3 }
    private var frase: String {
        v.italia == "no"
            ? "L'Europa l'ha approvata \(v.daQuanto) fa. In Italia non è ancora arrivata: sono qui ad aspettarla con te."
            : "È arrivata in Italia. Ora il passo più importante è parlarne con il tuo medico."
    }
    private var percorsi: [String] {
        v.percorsi.compactMap { ["orfano": "Per una malattia rara", "condizionata": "Approvata in anticipo, con controlli in più",
                                  "prime": "Priorità europea (PRIME)", "accelerata": "Valutata più in fretta", "avanzata": "Terapia avanzata (genica o cellulare)",
                                  "eccezionale": "Approvata in circostanze eccezionali"][$0] }
    }

    var body: some View {
        Scheda {
            HStack(alignment: .top, spacing: 12) {
                MascotteView(umore: v.italia == "no" ? .attesa : .festa).frame(width: 64, height: 64)
                Text(frase).font(.title3).fixedSize(horizontal: false, vertical: true)
            }
            if !percorsi.isEmpty {
                FlowChips(testi: percorsi)
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(fermate.enumerated()), id: \.element.id) { i, f in
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 0) {
                            Circle()
                                .fill(f.fatto ? Color.tappaCorpo : Color.secondary.opacity(0.35))
                                .frame(width: i == attuale ? 26 : 18, height: i == attuale ? 26 : 18)
                                .overlay(Circle().stroke(Color.tappaCorpoChiaro, lineWidth: i == attuale ? 4 : 0))
                            if i < fermate.count - 1 {
                                Rectangle()
                                    .fill(fermate[i + 1].fatto ? Color.tappaCorpo : Color.secondary.opacity(0.3))
                                    .frame(width: 4, height: lunghezza(dopo: i))
                            }
                        }
                        .frame(width: 26)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(f.titolo).font(i == attuale ? .title3.bold() : .body.weight(.semibold))
                            Text(f.quando).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.bottom, 8)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(i == attuale ? "Ora è qui" : (f.fatto ? "Fatto" : "Ancora da fare"))
                }
            }
            .padding(.top, 6)
        }
    }

    /// Road length between stops grows with the real months (between 28 and 140 points).
    private func lunghezza(dopo i: Int) -> CGFloat {
        let mesi: Int
        switch i {
        case 0: mesi = v.date.parere.map { Viaggio.mesi(da: $0, a: Viaggio.giorno(v.date.europa) ?? .now) } ?? 1
        case 1: mesi = v.italia == "no" ? v.mesiDallEuropa : 6
        default: mesi = 3
        }
        return min(140, 28 + CGFloat(mesi) * 6)
    }
}

/// A card on the calm background.
struct Scheda<Contenuto: View>: View {
    @ViewBuilder var contenuto: Contenuto
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { contenuto }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct FlowChips: View {
    let testi: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(testi, id: \.self) { t in
                Text(t).font(.footnote.weight(.semibold))
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(Color.tappaCorpo.opacity(0.15), in: Capsule())
            }
        }
    }
}
