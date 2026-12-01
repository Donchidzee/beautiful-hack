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
    @State private var intanto = false
    @State private var fonti = false
    @State private var altre = false
    @State private var fermata: Fermata?
    @State private var scelto: Viaggio?

    private var malattia: String { profili.profilo.malattia ?? "la tua malattia" }
    private var tutte: [Viaggio] { Viaggi.per(Viaggi.inglese(profili.profilo)) }
    private var recenti: [Viaggio] { tutte.filter { $0.mesiDallEuropa <= 60 } }
    private var attuale: Viaggio? { scelto ?? recenti.first ?? tutte.first }

    var body: some View {
        NavigationStack {
            ZStack {
                CalmaSfondo()
                VStack(spacing: 26) {
                    Spacer(minLength: 0)
                    if let v = attuale {
                        VoltoTappa(umore: v.italia != "no" ? .festa : .attesa).frame(width: 200, height: 200).entrata(0)
                        Text(frase(v))
                            .font(.title2.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(Color.inchiostro)
                            .fixedSize(horizontal: false, vertical: true)
                            .entrata(1)
                        StradaCalma(v: v) { fermata = $0 }
                            .padding(.top, 6)
                            .entrata(2)
                        Spacer(minLength: 0)
                        BottoneCalmo(titolo: "Cosa posso fare intanto?") { intanto = true }.entrata(3)
                        if recenti.count > 1 {
                            Button("Altre \(recenti.count - 1) cure nuove") { altre = true }
                                .font(.callout.weight(.medium)).foregroundStyle(Color.inchiostro.opacity(0.8))
                        }
                    } else {
                        VoltoTappa(umore: .pensiero).frame(width: 200, height: 200).entrata(0)
                        Text("Dimmi per quale malattia, e ti mostro il viaggio vero delle cure nuove.")
                            .font(.title2.weight(.semibold)).multilineTextAlignment(.center).foregroundStyle(Color.inchiostro)
                        Spacer(minLength: 0)
                        BottoneCalmo(titolo: "Rispondi alle domande") { profili.rifai() }.entrata(2)
                    }
                }
                .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { fonti = true } label: { Image(systemName: "info.circle") }.tint(Color.inchiostro).accessibilityLabel("Fonti")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { respira = true } label: { Image(systemName: "wind") }.tint(Color.inchiostro).accessibilityLabel("Respira con Tappa")
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .tavolozza(.pesca)
            .fullScreenCover(isPresented: $respira) { RespiraView() }
            .sheet(isPresented: $intanto) {
                if let v = attuale {
                    IntantoTessere(v: v, malattia: malattia) {
                        intanto = false
                        mappa.cerca(profili.profilo.malattia ?? "")
                        mappa.apri = true
                    }
                    .presentationDetents([.medium, .large])
                    .tavolozza(.pesca)
                }
            }
            .sheet(item: $fermata) { f in DettaglioFermata(f: f).presentationDetents([.height(300)]) }
            .sheet(isPresented: $fonti) { FontiView().presentationDetents([.medium]) }
            .sheet(isPresented: $altre) {
                AltreCure(cure: recenti, scelta: attuale?.id) { scelto = $0; altre = false }.presentationDetents([.medium, .large])
            }
        }
    }

    private func frase(_ v: Viaggio) -> String {
        switch v.italia {
        case "no": return "Una cura nuova per \(malattia) è stata approvata in Europa \(v.daQuanto) fa. In Italia non è ancora arrivata."
        case "ospedale": return "Una cura nuova per \(malattia) è stata approvata in Europa ed è arrivata in Italia, negli ospedali."
        default: return "Una cura nuova per \(malattia) è stata approvata in Europa ed è già arrivata in Italia."
        }
    }
}

// MARK: - The road

struct Fermata: Identifiable {
    let id: String, titolo: String, quando: String, testo: String, segni: [String]
}

/// Three stops on a Metal road. Done part glows, lights drift toward where the cure is now. Tap a stop for its date.
struct StradaCalma: View {
    let v: Viaggio
    var tocca: (Fermata) -> Void
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    @Environment(\.tavolozza) private var tav
    @State private var arrivo = Date.distantFuture

    private var inItalia: Bool { v.italia != "no" }
    /// On arrival the road fills slowly (2.4 s, easing) up to where the cure is now.
    private func riempito(_ ora: Date) -> Double {
        if riduciMovimento { return progresso }
        let k = min(1, max(0, ora.timeIntervalSince(arrivo) / 2.4))
        return progresso * (1 - pow(1 - k, 3))
    }
    private var progresso: Double { inItalia ? 0.75 : 0.38 }
    private var fermate: [Fermata] {
        let segni = v.percorsi.compactMap { ["orfano": "Per una malattia rara", "condizionata": "Approvata in anticipo, con controlli in più",
                                             "prime": "Priorità europea (PRIME)", "accelerata": "Valutata più in fretta",
                                             "avanzata": "Terapia avanzata (genica o cellulare)", "eccezionale": "Approvata in circostanze eccezionali"][$0] }
        return [
            Fermata(id: "europa", titolo: "Approvata in Europa", quando: Viaggio.data(v.date.europa),
                    testo: v.date.parere.map { "Gli esperti dell'Agenzia europea per i medicinali hanno detto sì a \(Viaggio.data($0))." } ?? "L'Agenzia europea per i medicinali l'ha valutata.", segni: segni),
            Fermata(id: "italia", titolo: StatoItalia.testo(v.italia), quando: inItalia ? "Confezioni autorizzate da AIFA" : "In attesa da \(v.daQuanto)",
                    testo: inItalia ? "AIFA ha autorizzato le confezioni per l'Italia." : "Ora tocca all'Italia: AIFA deve autorizzarla e decidere se il Servizio sanitario la paga.", segni: []),
            Fermata(id: "medico", titolo: "Dal tuo medico", quando: "Il passo più importante",
                    testo: "Solo il tuo medico sa se questa cura fa per te, e se il Servizio sanitario la paga.", segni: []),
        ]
    }
    private var attuale: Int { inItalia ? 2 : 1 }

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { g in
                ZStack {
                    TimelineView(.animation(paused: riduciMovimento)) { ctx in
                        let t = Respiro.tempo(ctx.date)
                        Rectangle().fill(.white)
                            .colorEffect(ShaderLibrary.strada(.float2(CGSize(width: g.size.width, height: 14)), .float(Float(t)),
                                                              .float(Float(riempito(ctx.date))), .float(Float(Respiro.valore(t))), .color(tav.accento)))
                            .frame(height: 14)
                    }
                    ForEach(Array(fermate.enumerated()), id: \.element.id) { i, f in
                        let x = g.size.width * CGFloat(i) / CGFloat(fermate.count - 1)
                        Button { tocca(f) } label: {
                            ZStack {
                                Circle().fill(i < attuale || (i == 1 && inItalia) ? tav.accento : tav.accento.opacity(0.25))
                                    .frame(width: i == attuale ? 22 : 16, height: i == attuale ? 22 : 16)
                                if i == attuale { Circle().stroke(tav.accento.opacity(0.55), lineWidth: 3).frame(width: 34, height: 34) }
                            }
                            .frame(width: 48, height: 48).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .position(x: x, y: g.size.height / 2)
                        .accessibilityLabel("\(f.titolo), \(f.quando)")
                        .accessibilityValue(i == attuale ? "Ora è qui" : "")
                    }
                }
            }
            .frame(height: 48)
            .padding(.horizontal, 16)
            HStack {
                Text("Europa"); Spacer(); Text("Italia"); Spacer(); Text("Medico")
            }
            .font(.footnote.weight(.semibold)).foregroundStyle(Color.inchiostro.opacity(0.8))
            .accessibilityHidden(true)
        }
        .onAppear { if arrivo == .distantFuture { arrivo = .now } }
        .onChange(of: v.id) { _, _ in arrivo = .now }
    }
}

private struct DettaglioFermata: View {
    let f: Fermata
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(f.titolo).font(.title2.bold())
            Text(f.quando).font(.headline).foregroundStyle(Color.tappaCorpo)
            Text(f.testo).fixedSize(horizontal: false, vertical: true)
            ForEach(f.segni, id: \.self) { Label($0, systemImage: "sparkle").font(.callout) }
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - «Cosa posso fare intanto?»: three tiles, one page each

struct Tessera: View {
    let icona: String, titolo: String, sotto: String
    @Environment(\.tavolozza) private var tav
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icona).font(.title2).foregroundStyle(.white)
                .frame(width: 52, height: 52).background(tav.accento, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(titolo).font(.headline).foregroundStyle(.primary)
                Text(sotto).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }
        .padding(16)
        .vetro(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct IntantoTessere: View {
    let v: Viaggio
    let malattia: String
    var apriStudi: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Button(action: apriStudi) { Tessera(icona: "map.fill", titolo: "Studi aperti", sotto: "Dove si studia una cura per \(malattia)") }
                        .buttonStyle(PressioneCalma()).entrata(0)
                    NavigationLink { StradeConIlMedico(v: v, malattia: malattia) } label: {
                        Tessera(icona: "stethoscope", titolo: "Con il tuo medico", sotto: v.italia == "no" ? "Le strade previste dalla legge" : "Le domande da fargli")
                    }
                    .buttonStyle(PressioneCalma()).entrata(1)
                    NavigationLink { PraticoView() } label: {
                        Tessera(icona: "folder.fill", titolo: "Il lato pratico", sotto: "Carte, rinnovi e viaggi")
                    }
                    .buttonStyle(PressioneCalma()).entrata(2)
                }
                .padding(20)
            }
            .background(CalmaSfondo())
            .navigationTitle("Cosa posso fare intanto?")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct StradeConIlMedico: View {
    let v: Viaggio
    let malattia: String
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if v.italia == "no" {
                    Text("Quando una cura è approvata in Europa ma non ancora in Italia, la legge prevede alcune strade. Le chiede sempre il medico.")
                        .font(.title3).fixedSize(horizontal: false, vertical: true)
                    ForEach([("1.circle.fill", "Legge 648/96", "Il Servizio sanitario può pagarla quando non ci sono alternative valide."),
                             ("2.circle.fill", "Fondo AIFA", "Per malattie rare e cure non ancora disponibili."),
                             ("3.circle.fill", "Uso compassionevole", "Il produttore la fornisce gratis, con il parere del comitato etico.")], id: \.1) { icona, titolo, testo in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: icona).font(.title2).foregroundStyle(Color.tappaCorpo)
                            VStack(alignment: .leading, spacing: 2) { Text(titolo).font(.headline); Text(testo).foregroundStyle(.secondary) }
                        }
                    }
                    Text("Fonte: AIFA, «Accesso precoce e uso off-label».").font(.footnote).foregroundStyle(.secondary)
                } else {
                    Text("È già in Italia. Chiedi al tuo medico se fa per te e se il Servizio sanitario la paga.")
                        .font(.title3).fixedSize(horizontal: false, vertical: true)
                }
                ShareLink(item: "Buongiorno dottore, ho letto che per \(malattia) l'Agenzia europea per i medicinali ha autorizzato una cura nuova a \(Viaggio.data(v.date.europa)) (codice EMA \(v.codice)). Possiamo parlarne alla prossima visita? Grazie.") {
                    Label("Manda al tuo medico", systemImage: "paperplane.fill").font(.headline).frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent).tint(.tappaCorpo)
            }
            .padding(24)
        }
        .navigationTitle("Con il tuo medico")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AltreCure: View {
    let cure: [Viaggio]
    let scelta: String?
    var scegli: (Viaggio) -> Void
    var body: some View {
        NavigationStack {
            List(cure) { v in
                Button { scegli(v) } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Approvata in Europa a \(Viaggio.data(v.date.europa))").font(.body.weight(.semibold)).foregroundStyle(.primary)
                            Text(StatoItalia.testo(v.italia)).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if v.id == scelta { Image(systemName: "checkmark").foregroundStyle(Color.tappaCorpo) }
                    }
                    .frame(minHeight: 44)
                }
            }
            .navigationTitle("Le cure nuove").navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct FontiView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Da dove vengono i dati").font(.title2.bold())
            Text("Agenzia europea per i medicinali (EMA), medicinali autorizzati: date e percorsi.")
            Text("AIFA, dati aperti dei medicinali autorizzati: se c'è in Italia.")
            Text("Aggiornati a \(Viaggio.data(Viaggi.aggiornato)). Nessun nome di farmaco o di azienda: il codice EMA serve al tuo medico per ritrovarla.")
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum StatoItalia {
    static func testo(_ s: String) -> String {
        switch s {
        case "si": return "Arrivata in Italia"
        case "ospedale": return "In Italia, negli ospedali"
        default: return "Non ancora in Italia"
        }
    }
}
