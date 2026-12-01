import SwiftUI
import UIKit

/// The first conversation with Tappa: four short questions, each skippable, to personalise the app.
/// It never asks for symptoms, tests, age or a name (rule 7 and data minimisation); a symptom or an emergency
/// gets the doctor or 112. The answers stay on this phone (rules 1 and 10).
/// Accessibility: VoiceOver reads each message of Tappa as it arrives (focus moves to it, paced to the reading time);
/// every bubble says who speaks; questions are headings; Dynamic Type up to the largest sizes (buttons stack, the
/// regions become one column, the answers scroll); haptics on each answer, on an emergency and at the end; Reduce
/// Motion stops the mascot and the slide-in; touch targets of at least 44 pt; AA contrast in light, dark and high contrast.
struct OnboardingView: View {
    @EnvironmentObject private var profili: ProfiloStore
    private let c = Contenuti.shared
    private var o: Onboarding { c.onboarding }

    enum Fase { case intro, perChi, malattia, conferma, regione, distanza, fine }
    struct Riga: Identifiable, Equatable { let id = UUID(); let daTappa: Bool; let testo: String; var domanda = false }

    @State private var fase: Fase = .intro
    @State private var righe: [Riga] = []
    @State private var scrive = false
    @State private var occupato = true
    @State private var testo = ""
    @State private var bozza = Profilo()
    @State private var proposta: MalattiaCapita?
    @State private var emergenza = false
    @State private var saltella = false
    @State private var tocchi = 0                       // one light haptic per answer
    @AccessibilityFocusState private var focoRiga: UUID?
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    @Environment(\.dynamicTypeSize) private var dimensione
    private var a: AccessibilitaOnboarding { o.accessibilita }
    private var grande: Bool { dimensione.isAccessibilitySize }
    private var molla: Animation? { riduciMovimento ? nil : .spring(duration: 0.35) }

    var body: some View {
        VStack(spacing: 0) {
            testata
            ScrollViewReader { lettore in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if fase == .intro || fase == .fine {
                            MascotteView(umore: .festa)
                                .frame(width: grande ? 90 : 130, height: grande ? 90 : 130)
                                .offset(y: saltella && !riduciMovimento ? -8 : 0)
                                .animation(riduciMovimento ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: saltella)
                                .accessibilityHidden(true)
                                .accessibilityIgnoresInvertColors()
                                .frame(maxWidth: .infinity)
                                .padding(.top, 6)
                                .onAppear { saltella = true }
                        }
                        ForEach(righe) { riga in
                            BollaOnboarding(riga: riga, umore: umore, testi: a)
                                .id(riga.id)
                                .accessibilityFocused($focoRiga, equals: riga.id)
                                .transition(riduciMovimento ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        }
                        if scrive { StaScrivendo(umore: umore, fermo: riduciMovimento, etichetta: a.scrive).id("scrive") }
                        if fase == .fine && !scrive { riepilogo.id("riepilogo") }
                    }
                    .padding()
                }
                .defaultScrollAnchor(.bottom)
                .onChange(of: righe.count) { _, _ in
                    let bersaglio: AnyHashable? = fase == .fine ? AnyHashable("riepilogo") : righe.last.map { AnyHashable($0.id) }
                    if let bersaglio { withAnimation(riduciMovimento ? nil : .default) { lettore.scrollTo(bersaglio, anchor: .bottom) } }
                }
                .onChange(of: scrive) { _, ora in
                    if ora { withAnimation(riduciMovimento ? nil : .default) { lettore.scrollTo("scrive", anchor: .bottom) } }
                }
            }
            Group {
                // At the largest text sizes the answers scroll instead of covering the conversation (the regions scroll on their own).
                if grande && fase != .regione { ScrollView { risposte.padding() }.frame(maxHeight: 360).fixedSize(horizontal: false, vertical: true) }
                else { risposte.padding() }
            }
                .frame(maxWidth: .infinity)
                .background(.ultraThinMaterial)
                .disabled(occupato)
                .opacity(occupato ? 0.5 : 1)
        }
        .background(
            LinearGradient(colors: [Color.tappaCorpo.opacity(0.14), Color(.systemBackground)], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
        )
        .task { await avvia() }
        .sensoryFeedback(.selection, trigger: tocchi)
        .sensoryFeedback(.warning, trigger: emergenza) { _, ora in ora }
    }

    // MARK: Top bar: progress and «Salta»

    private var testata: some View {
        HStack {
            HStack(spacing: 6) {
                ForEach(1...4, id: \.self) { i in
                    Capsule()
                        .fill(i <= numero ? Color.tappaCorpo : Color.lineaFutura)
                        .frame(width: i == numero ? 24 : 9, height: 9)
                }
            }
            .animation(riduciMovimento ? nil : .spring(duration: 0.4), value: numero)
            .accessibilityElement()
            .accessibilityLabel(numero > 0 ? a.progresso.replacingOccurrences(of: "{n}", with: "\(numero)").replacingOccurrences(of: "{totale}", with: "4") : a.benvenuto)
            Spacer()
            if fase != .fine {
                Button { completa() } label: {
                    Text(o.salta).font(.body.bold()).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                }
                .tint(.tappaTesto)
                .accessibilityHint(a.saltaAiuto)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    private var numero: Int {
        switch fase {
        case .intro: 0
        case .perChi: 1
        case .malattia, .conferma: 2
        case .regione: 3
        case .distanza: 4
        case .fine: 4
        }
    }

    private var umore: Umore {
        switch fase {
        case .intro, .fine: .festa
        case .conferma: .pensiero
        default: .attesa
        }
    }

    // MARK: The answers, at the bottom, as big buttons

    @ViewBuilder private var risposte: some View {
        switch fase {
        case .intro:
            GrandeBottone(titolo: o.iniziamo) { Task { await iniziamo() } }
        case .perChi:
            Scelte(voci: o.domanda("perChi").risposte) { i, s in Task { await sceltoPerChi(i, s) } }
        case .malattia:
            VStack(spacing: 10) {
                if emergenza, let tel = URL(string: "tel:112") {
                    Link(destination: tel) { Label("Chiama il 112", systemImage: "phone.fill").font(.title3.bold()).frame(maxWidth: .infinity, minHeight: 44) }
                        .buttonStyle(.borderedProminent).tint(Color(red: 0xB8 / 255, green: 0x1C / 255, blue: 0x1C / 255)).controlSize(.large)
                        .accessibilityLabel(a.chiama112)
                }
                HStack(spacing: 8) {
                    TextField(o.domanda("malattia").aiuto ?? "", text: $testo, axis: .vertical)
                        .lineLimit(1...4)
                        .textFieldStyle(.roundedBorder)
                        .font(.title3)
                        .frame(minHeight: 44)
                        .submitLabel(.done)
                        .onSubmit(invia)
                        .accessibilityLabel(a.campoMalattia)
                        .accessibilityHint(a.campoAiuto)
                    Button(action: invia) { Image(systemName: "arrow.up.circle.fill").font(.largeTitle).frame(minWidth: 44, minHeight: 44) }
                        .tint(.tappaTesto)
                        .accessibilityLabel(a.invia)
                        .disabled(testo.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                Button { Task { await saltaMalattia() } } label: { Text(o.domanda("malattia").risposte.first ?? "").font(.body) }
                    .buttonStyle(StileRisposta())
            }
        case .conferma:
            // Side by side; stacked at the largest text sizes so no word is cut.
            let disposizione = grande ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
            disposizione {
                GrandeBottone(titolo: o.confermaSi) { Task { await confermaSi() } }
                Button { Task { await confermaNo() } } label: { Text(o.confermaNo).font(.title3) }
                    .buttonStyle(StileRisposta())
            }
        case .regione:
            VStack(spacing: 8) {
                ScrollView {
                    // Two columns; one at the largest text sizes, so long names («Friuli-Venezia Giulia») are never cut.
                    LazyVGrid(columns: grande ? [GridItem(.flexible())] : [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(Regioni.tutte, id: \.nome) { r in
                            Button { Task { await sceltaRegione(r.nome) } } label: { Text(r.nome).font(.body) }
                                .buttonStyle(StileRisposta())
                        }
                    }
                    .padding(2)
                }
                .frame(maxHeight: grande ? 320 : 250)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(a.regioniAiuto)
                Button { Task { await sceltaRegione(nil) } } label: { Text(o.domanda("regione").risposte.first ?? "").font(.body) }
                    .buttonStyle(StileRisposta())
            }
        case .distanza:
            let d = o.domanda("distanza")
            // Without a region, kilometres from home make no sense: only «in tutta Italia» or «anche all'estero».
            let indici = bozza.regione == nil ? (d.risposteSenzaRegione ?? Array(d.risposte.indices)) : Array(d.risposte.indices)
            Scelte(voci: indici.map { d.risposte[$0] }) { i, s in Task { await sceltaDistanza(indici[i], s) } }
        case .fine:
            GrandeBottone(titolo: o.inizia) { completa() }
        }
    }

    private var riepilogo: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(o.riepilogo).font(.headline).accessibilityAddTraits(.isHeader)
            RigaRiepilogo(icona: "person.fill", testo: o.domanda("perChi").risposte[min(bozza.perChi, 2)])
            RigaRiepilogo(icona: "cross.case.fill", testo: bozza.malattia ?? "Malattia: non ancora indicata")
            RigaRiepilogo(icona: "mappin.and.ellipse", testo: bozza.regione ?? "Regione: non indicata")
            RigaRiepilogo(icona: "car.fill", testo: o.domanda("distanza").risposte[min(bozza.distanza, 3)])
            Label(o.privacy, systemImage: "lock.fill").font(.footnote).foregroundStyle(Color(.label).opacity(0.8))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color(.systemBackground)).shadow(color: .black.opacity(0.08), radius: 8, y: 3))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(a.riepilogo)
    }

    // MARK: The conversation

    private func di(_ frase: String, domanda: Bool = false) async {
        guard !frase.isEmpty else { return }
        scrive = true
        try? await Task.sleep(nanoseconds: 700_000_000)
        scrive = false
        let riga = Riga(daTappa: true, testo: frase, domanda: domanda)
        withAnimation(molla) { righe.append(riga) }
        if UIAccessibility.isVoiceOverRunning {
            // VoiceOver reads the new message (focus moves to it); the next one waits until it has been read.
            try? await Task.sleep(nanoseconds: 150_000_000)
            focoRiga = riga.id
            try? await Task.sleep(for: .seconds(max(1.2, Double(frase.count) * 0.07)))
        }
    }

    private func utente(_ frase: String) {
        tocchi += 1
        withAnimation(molla) { righe.append(Riga(daTappa: false, testo: frase)) }
    }

    private func avvia() async {
        guard righe.isEmpty else { return }
        for frase in o.intro { await di(frase) }
        occupato = false
        if let copione = UserDefaults.standard.string(forKey: "onboardingDemo"), !copione.isEmpty { await recita(copione) }
    }

    private func iniziamo() async {
        occupato = true
        utente(o.iniziamo)
        fase = .perChi
        await di(o.domanda("perChi").testo, domanda: true)
        occupato = false
    }

    private func sceltoPerChi(_ indice: Int, _ scelta: String) async {
        occupato = true
        utente(scelta)
        bozza.perChi = indice
        await di(o.commenti["perChi"] ?? "")
        fase = .malattia
        await di(o.domanda("malattia").testo, domanda: true)
        occupato = false
    }

    private func invia() {
        let t = testo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        testo = ""
        Task { await malattiaScritta(t) }
    }

    /// The safety guards come first: an emergency gets 112, a symptom or a question on medicines gets the doctor.
    /// Otherwise the on-device model only finds the illness's name; the person confirms it.
    private func malattiaScritta(_ t: String) async {
        occupato = true
        utente(t)
        if let guardia = Instradatore.instrada(t, in: c).guardia {
            emergenza = guardia.id == "emergenza"
            await di(emergenza || guardia.id == "acquisto" ? guardia.risposta : o.sintomi)
            occupato = false
            return
        }
        emergenza = false
        scrive = true
        var capita = await ModelloSulTelefono.capisci(domanda: Contenuti.shared.ai.prefissoMalattia + "\(t)")
        if capita == nil {     // the on-device model may still be loading right after launch: one more try
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            capita = await ModelloSulTelefono.capisci(domanda: Contenuti.shared.ai.prefissoMalattia + "\(t)")
        }
        if capita == nil, case let (nomeNoto, inglese)? = c.dalDizionario(t) {
            capita = MalattiaCapita(malattia: nomeNoto, inglese: inglese, ingleseGenerale: "", italianoGenerale: "")
        }
        scrive = false
        let nome = Self.soloNome(capita.map { $0.malattia }.flatMap { $0.isEmpty ? nil : $0 } ?? t)
        // Never search the registry with Italian words: without the model's English term, the home card asks it later.
        let inglese = capita.map { $0.inglese.trimmingCharacters(in: .whitespaces) } ?? ""
        proposta = MalattiaCapita(malattia: nome, inglese: inglese, ingleseGenerale: capita?.ingleseGenerale ?? "", italianoGenerale: capita?.italianoGenerale ?? "")
        fase = .conferma
        await di(o.conferma.replacingOccurrences(of: "{malattia}", with: nome), domanda: true)
        occupato = false
    }

    /// «Ho una sclerosi multipla» → «sclerosi multipla»: Tappa repeats only the illness's name, never the whole sentence.
    static func soloNome(_ frase: String) -> String {
        var t = frase.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        let prefissi = #"^(?i)(ciao|salve|allora|io|ho|ha|soffro di|soffre di|mi hanno (detto|diagnosticato)|gli hanno diagnosticato|le hanno diagnosticato|hanno diagnosticato|il medico (mi )?ha detto|vorrei sapere (della|del|di)|cerco (una cura per)?|una cura per|è|e|una|uno|un|la|il|lo|l'|di|della|del|mia|mio|sua|suo)\s+"#
        while let r = t.range(of: prefissi, options: .regularExpression) { t.removeSubrange(r) }
        if t.lowercased().hasPrefix("l'") { t.removeFirst(2) }
        return t.isEmpty ? frase : t
    }

    private func confermaSi() async {
        occupato = true
        utente(o.confermaSi)
        bozza.malattia = proposta?.malattia
        bozza.malattiaInglese = proposta.flatMap { $0.inglese.isEmpty ? nil : $0.inglese }
        fase = .regione
        await di(o.domanda("regione").testo, domanda: true)
        occupato = false
    }

    private func confermaNo() async {
        occupato = true
        utente(o.confermaNo)
        fase = .malattia
        await di(o.nonCapita)
        occupato = false
    }

    private func saltaMalattia() async {
        occupato = true
        utente(o.domanda("malattia").risposte.first ?? "")
        await di(o.commenti["malattiaSaltata"] ?? "")
        fase = .regione
        await di(o.domanda("regione").testo, domanda: true)
        occupato = false
    }

    private func sceltaRegione(_ nome: String?) async {
        occupato = true
        utente(nome ?? (o.domanda("regione").risposte.first ?? ""))
        bozza.regione = nome
        await di(o.commenti[nome == nil ? "regioneSaltata" : "regione"] ?? "")
        fase = .distanza
        let d = o.domanda("distanza")
        await di(nome == nil ? (d.testoSenzaRegione ?? d.testo) : d.testo, domanda: true)
        occupato = false
    }

    private func sceltaDistanza(_ indice: Int, _ scelta: String) async {
        occupato = true
        utente(scelta)
        bozza.distanza = indice
        await di(o.commenti["distanza"] ?? "")
        fase = .fine
        await di(o.fine)
        occupato = false
    }

    private func completa() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        var finale = bozza
        finale.completato = true
        profili.salva(finale)
    }

    /// Demo and screenshots: `-onboardingDemo "Per me|sclerosi multipla|Campania|Fino a 300 km"`,
    /// optionally `-onboardingFino 2` to stop after that many answers.
    private func recita(_ copione: String) async {
        let parti = copione.split(separator: "|").map { String($0) }
        let fino = UserDefaults.standard.integer(forKey: "onboardingFino")
        let limite = fino > 0 ? fino : parti.count
        func pausa() async { try? await Task.sleep(nanoseconds: 1_200_000_000) }
        await pausa(); await iniziamo()
        if limite > 0, parti.count > 0 {
            let voci = o.domanda("perChi").risposte
            await pausa(); await sceltoPerChi(voci.firstIndex(of: parti[0]) ?? 0, parti[0])
        }
        if limite > 1, parti.count > 1 {
            await pausa(); await malattiaScritta(parti[1])
            if fase == .conferma { await pausa(); await confermaSi() }
        }
        if limite > 2, parti.count > 2 { await pausa(); await sceltaRegione(Regioni.tutte.first { $0.nome == parti[2] }?.nome) }
        if limite > 3, parti.count > 3 {
            let voci = o.domanda("distanza").risposte
            await pausa(); await sceltaDistanza(voci.firstIndex(of: parti[3]) ?? 1, parti[3])
        }
        if UserDefaults.standard.bool(forKey: "onboardingCompleta") { await pausa(); await pausa(); completa() }
    }
}

// MARK: Pieces

/// One bubble = one VoiceOver element that says who speaks; the mascot is decoration.
private struct BollaOnboarding: View {
    let riga: OnboardingView.Riga
    let umore: Umore
    let testi: AccessibilitaOnboarding

    var body: some View {
        contenuto
            .accessibilityElement(children: .ignore)
            .accessibilityLabel((riga.daTappa ? testi.tappaDice : testi.haiRisposto).replacingOccurrences(of: "{testo}", with: riga.testo))
            .accessibilityAddTraits(riga.domanda ? .isHeader : [])
    }

    @ViewBuilder private var contenuto: some View {
        if riga.daTappa {
            HStack(alignment: .bottom, spacing: 8) {
                MascotteView(umore: umore).frame(width: 40, height: 40).accessibilityIgnoresInvertColors()
                Text(riga.testo)
                    .font(.title3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(.systemBackground)).shadow(color: .black.opacity(0.06), radius: 4, y: 2))
                Spacer(minLength: 30)
            }
        } else {
            HStack {
                Spacer(minLength: 60)
                Text(riga.testo)
                    .font(.title3.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.tappaCorpo))
                    .foregroundStyle(.white)
            }
        }
    }
}

private struct StaScrivendo: View {
    let umore: Umore
    let fermo: Bool          // Reduce Motion: the dots stay still
    let etichetta: String

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            MascotteView(umore: umore).frame(width: 40, height: 40)
            TimelineView(.periodic(from: .now, by: 0.25)) { contesto in
                let attivo = fermo ? 1 : Int(contesto.date.timeIntervalSinceReferenceDate / 0.25) % 3
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Circle().fill(i == attivo ? Color.tappaCorpo : Color.lineaFutura).frame(width: 10, height: 10)
                    }
                }
                .padding(16)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(.systemBackground)))
            }
            Spacer()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(etichetta)
    }
}

private struct Scelte: View {
    let voci: [String]
    let azione: (Int, String) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Array(voci.enumerated()), id: \.offset) { i, voce in
                Button { azione(i, voce) } label: { Text(voce).font(.title3) }
                    .buttonStyle(StileRisposta())
            }
        }
    }
}

private struct GrandeBottone: View {
    let titolo: String
    let azione: () -> Void

    var body: some View {
        Button(action: azione) {
            Text(titolo).font(.title3.bold()).multilineTextAlignment(.center).frame(maxWidth: .infinity, minHeight: 44).padding(.vertical, 4)
        }
        .buttonStyle(.borderedProminent)
        .tint(.tappaCorpo)
    }
}

private struct RigaRiepilogo: View {
    let icona: String
    let testo: String

    var body: some View {
        Label(testo, systemImage: icona).font(.body)
    }
}

/// The answers: white with a green outline and green text, AA contrast in light, dark and high contrast; at least
/// 48 pt tall; the text wraps instead of shrinking at large sizes.
private struct StileRisposta: ButtonStyle {
    @Environment(\.isEnabled) private var attivo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color.tappaTesto)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 48)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(configuration.isPressed ? Color.tappaCorpo.opacity(0.12) : Color(.systemBackground)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.tappaTesto, lineWidth: 2))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
