import SwiftUI

/// «Domande»: a quiet conversation with one person. Before you ask: Tappa, one question («Cosa vuoi sapere?»), three
/// big questions and one clear box. After you ask: only your question and Tappa's answer, big; earlier exchanges fold
/// away. The guards, sources, 112, AIFA and the doctor are all still here (Chatbot is unchanged).
struct ChatView: View {
    @EnvironmentObject private var chatbot: Chatbot
    @EnvironmentObject private var profili: ProfiloStore
    @EnvironmentObject private var mappa: MappaStudi
    @State private var testo = ""
    @State private var altre = false

    /// The conversation as exchanges, each starting with the person's question.
    private var scambi: [[Messaggio]] {
        var out: [[Messaggio]] = []
        for m in chatbot.messaggi {
            if m.daUtente || out.isEmpty { out.append([m]) } else { out[out.count - 1].append(m) }
        }
        return out
    }
    private var giaChieste: Set<String> { Set(chatbot.messaggi.filter(\.daUtente).map(\.testo)) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { lettore in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            if chatbot.messaggi.isEmpty && !chatbot.staPensando { benvenuto } else { conversazione }
                        }
                        .padding(20)
                        .animation(.easeOut(duration: 0.5), value: chatbot.messaggi.count)
                        .animation(.easeOut(duration: 0.4), value: chatbot.staPensando)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: chatbot.messaggi.count) { _, _ in
                        withAnimation(.easeInOut(duration: 0.6)) { lettore.scrollTo("ultimo", anchor: .top) }
                    }
                }
                barra
            }
            .background(CalmaSfondo())
            .navigationTitle("Domande")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    // MARK: before the first question

    private var benvenuto: some View {
        VStack(spacing: 22) {
            VoltoTappa(umore: .festa).frame(width: 140, height: 140).entrata(0)
            VStack(spacing: 6) {
                Text("Cosa vuoi sapere?").font(.largeTitle.bold())
                Text("Tocca una domanda, oppure scrivila qui sotto.").font(.title3).foregroundStyle(Color.inchiostro.opacity(0.7))
            }
            .multilineTextAlignment(.center).foregroundStyle(Color.inchiostro).entrata(1)
            VStack(spacing: 12) {
                if let malattia = profili.profilo.malattia {
                    DomandaGrande(icona: "magnifyingglass", testo: "Cerca studi su \(malattia)", principale: true) {
                        chatbot.chiedi("C'è una cura per \(malattia)?" + (profili.profilo.regione.map { " Vivo in \($0)." } ?? ""))
                    }
                    .entrata(2)
                }
                ForEach(Array(chatbot.contenuti.suggerimenti.prefix(2).enumerated()), id: \.element) { i, s in
                    DomandaGrande(icona: "questionmark.bubble", testo: s) { chatbot.chiedi(s) }.entrata(3 + i)
                }
                if altre {
                    ForEach(Array(chatbot.contenuti.suggerimenti.dropFirst(2)), id: \.self) { s in
                        DomandaGrande(icona: "questionmark.bubble", testo: s) { chatbot.chiedi(s) }
                            .transition(.opacity.combined(with: .offset(y: 10)))
                    }
                }
                if chatbot.contenuti.suggerimenti.count > 2 {
                    Button(altre ? "Meno domande" : "Altre domande") { withAnimation(.easeInOut(duration: 0.5)) { altre.toggle() } }
                        .font(.body.weight(.semibold)).foregroundStyle(Color.tappaCorpo).frame(minHeight: 44)
                        .entrata(5)
                }
            }
            Label(chatbot.modelloDisponibile ? "Risposte dalle fonti ufficiali, con l'AI del telefono" : "Risposte dalle fonti ufficiali",
                  systemImage: "checkmark.seal")
                .font(.footnote).foregroundStyle(Color.inchiostro.opacity(0.6)).entrata(6)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: after a question: only the last exchange, big

    @ViewBuilder private var conversazione: some View {
        let tutti = scambi
        let prima = tutti.dropLast()
        let ultimo = tutti.last ?? []
        if !prima.isEmpty {
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(prima.flatMap { $0 }) { m in Bolla(messaggio: m) }
                }
                .padding(.top, 10)
            } label: {
                Label("Domande di prima (\(prima.count))", systemImage: "clock.arrow.circlepath")
                    .font(.body.weight(.semibold)).foregroundStyle(Color.inchiostro)
            }
            .tint(.tappaCorpo)
            .padding(16)
            .background(.white.opacity(0.6), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        VStack(alignment: .leading, spacing: 16) {
            if let domanda = ultimo.first(where: \.daUtente) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Hai chiesto").font(.subheadline).foregroundStyle(Color.inchiostro.opacity(0.6))
                    Text(domanda.testo).font(.title3.bold()).foregroundStyle(Color.inchiostro)
                }
            }
            HStack(alignment: .top, spacing: 12) {
                VoltoTappa(umore: chatbot.staPensando ? .pensiero : .festa).frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 12) {
                    let risposte = ultimo.filter { !$0.daUtente }
                    ForEach(risposte) { m in
                        ContenutoRisposta(messaggio: m, grande: true)
                            .transition(.opacity.combined(with: .offset(y: 14)))
                    }
                    if chatbot.staPensando { Pensa() }
                }
            }
        }
        .id("ultimo")
        if !chatbot.staPensando {
            let prossime = chatbot.contenuti.suggerimenti.filter { !giaChieste.contains($0) }.prefix(2)
            if !prossime.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Fai un'altra domanda").font(.headline).foregroundStyle(Color.inchiostro)
                    ForEach(Array(prossime), id: \.self) { s in
                        DomandaGrande(icona: "questionmark.bubble", testo: s) { chatbot.chiedi(s) }
                    }
                }
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
    }

    // MARK: the box

    private var barra: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                TextField("Scrivi qui la tua domanda", text: $testo, axis: .vertical)
                    .lineLimit(1...4)
                    .font(.title3)
                    .submitLabel(.send)
                    .onSubmit(invia)
                    .padding(.horizontal, 18).padding(.vertical, 14)
                    .background(.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                let vuoto = testo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                Button(action: invia) {
                    Image(systemName: "arrow.up").font(.title2.bold()).foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(Circle().fill(vuoto ? Color.inchiostro.opacity(0.25) : Color.tappaCorpo))
                }
                .buttonStyle(PressioneCalma())
                .disabled(vuoto)
                .accessibilityLabel("Invia")
                .animation(.easeInOut(duration: 0.3), value: vuoto)
            }
            Avvertenza(compatta: true)
        }
        .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 6)
    }

    private func invia() {
        let t = testo.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        chatbot.chiedi(t)
        testo = ""
    }
}

/// A big question you can tap: the whole row is the button.
private struct DomandaGrande: View {
    let icona: String
    let testo: String
    var principale = false
    var azione: () -> Void
    var body: some View {
        Button(action: azione) {
            HStack(spacing: 14) {
                Image(systemName: icona).font(.title3.weight(.semibold))
                    .foregroundStyle(principale ? .white : Color.tappaCorpo)
                    .frame(width: 30)
                Text(testo).font(.title3.weight(principale ? .bold : .regular)).multilineTextAlignment(.leading)
                    .foregroundStyle(principale ? .white : Color.inchiostro)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(principale ? .white.opacity(0.8) : Color.inchiostro.opacity(0.35))
            }
            .padding(.horizontal, 18).padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(principale ? AnyShapeStyle(Color.tappaCorpo) : AnyShapeStyle(.white.opacity(0.8)),
                        in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(PressioneCalma())
    }
}

/// While Tappa looks for the answer: a soft «Ci penso…» that breathes, no spinner.
private struct Pensa: View {
    @Environment(\.accessibilityReduceMotion) private var riduciMovimento
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: riduciMovimento)) { ctx in
            let r = riduciMovimento ? 1 : 0.55 + 0.45 * sin(ctx.date.timeIntervalSinceReferenceDate * 2.2)
            Text("Ci penso…").font(.title3).foregroundStyle(Color.inchiostro.opacity(r))
        }
        .padding(16)
        .background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityLabel("Tappa ci sta pensando")
    }
}

/// A past exchange in «Domande di prima»: the person's words on the right, Tappa's on the left.
private struct Bolla: View {
    let messaggio: Messaggio
    var body: some View {
        if messaggio.daUtente {
            HStack {
                Spacer(minLength: 40)
                Text(messaggio.testo)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.tappaCorpo))
                    .foregroundStyle(.white)
            }
        } else {
            HStack(alignment: .top, spacing: 8) {
                VoltoTappa(umore: .attesa).frame(width: 34, height: 34)
                ContenutoRisposta(messaggio: messaggio, grande: false)
                Spacer(minLength: 16)
            }
        }
    }
}

/// Tappa's answer with everything that comes with it: where the studies are, the map, pharmacies, 112, AIFA,
/// «domanda per il medico», the sources and the on-device AI note.
private struct ContenutoRisposta: View {
    @EnvironmentObject private var chatbot: Chatbot
    @EnvironmentObject private var mappa: MappaStudi
    let messaggio: Messaggio
    var grande: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(messaggio.testo).font(grande ? .title3 : .body).foregroundStyle(Color.inchiostro)
                .fixedSize(horizontal: false, vertical: true)
                    // Where the open studies are: city, country, distance, code. No link to a study (Tappa never directs
                    // to a specific therapy): the doctor decides, with the code.
                    ForEach(messaggio.siti) { sito in
                        HStack(spacing: 10) {
                            Image(systemName: "mappin.circle.fill").font(.title2).foregroundStyle(Color.tappaCorpo)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("\(sito.citta), \(sito.paese)").font(.subheadline.bold())
                                Text(sito.km.map { ($0 < 10 ? "nella tua zona" : "circa \($0) km") + " · \(sito.nct)" } ?? sito.nct).font(.caption)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.systemBackground)))
                        .accessibilityElement(children: .combine)
                    }
                    if let malattia = messaggio.malattiaCercata {
                        Button {
                            mappa.cerca(malattia)
                            mappa.apri = true
                        } label: {
                            Label(mappa.testi.vediMappa, systemImage: "map.fill").frame(maxWidth: .infinity).padding(.vertical, 4)
                        }
                        .buttonStyle(.bordered)
                        .tint(.tappaCorpo)
                    }
                    ForEach(messaggio.farmacie) { f in SchedaFarmacia(farmacia: f, testi: chatbot.contenuti.farmacie) }
                    if messaggio.azione == "usaPosizione" {
                        Button { chatbot.usaPosizione(per: messaggio.richiestaFarmacia) } label: {
                            Label(chatbot.contenuti.farmacie.usaPosizione, systemImage: "location.fill")
                                .font(.body.bold()).frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.tappaCorpo)
                    }
                    if messaggio.azione == "chiama112", let chiama = URL(string: "tel:112") {
                        Link(destination: chiama) { Label("Chiama il 112", systemImage: "phone.fill") }
                            .buttonStyle(.borderedProminent).tint(.red)
                    }
                    if messaggio.azione == "segnalaAifa", let url = messaggio.fonte.flatMap({ URL(string: $0.url) }) {
                        Link(destination: url) { Label("Segnala ad AIFA", systemImage: "exclamationmark.shield") }
                            .buttonStyle(.bordered)
                    }
                    if messaggio.azione == "domandaMedico" {
                        Label("Domanda da portare al medico", systemImage: "list.clipboard")
                            .font(.footnote.bold()).foregroundStyle(Color.tappaCorpo)
                    }
                    if let fonte = messaggio.fonte, let url = URL(string: fonte.url), messaggio.azione != "segnalaAifa" {
                        Link("Fonte: \(fonte.nome)", destination: url).font(.caption)
                    }
                    ForEach(messaggio.altreFonti, id: \.url) { altra in
                        if let url = URL(string: altra.url) { Link("Fonte: \(altra.nome)", destination: url).font(.caption) }
                    }
                    if let nota = messaggio.nota {
                        Text(nota).font(.caption2).foregroundStyle(.secondary)
                    }
                    if messaggio.daModello {
                        Text("Riformulato dall'AI del telefono, solo dalla fonte qui sopra.").font(.caption2).foregroundStyle(.secondary)
                    }
        }
        .padding(grande ? 18 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// One pharmacy: «Farmacia», the address, how far and how long on foot, and the map. Never a name or a ranking.
private struct SchedaFarmacia: View {
    let farmacia: FarmaciaTrovata
    let testi: FarmacieTesti

    private var quanto: String? {
        guard let km = farmacia.km else { return nil }
        let tempo = Farmacie.tempo(km, testi: testi).trimmingCharacters(in: CharacterSet(charactersIn: ", "))
        return Farmacie.distanza(km) + (tempo.isEmpty ? "" : " · " + tempo)
    }

    var body: some View {
        if let url = farmacia.mappa {
            Link(destination: url) {
                HStack(spacing: 10) {
                    Image(systemName: "cross.case.fill").font(.title2).foregroundStyle(Color.tappaCorpo)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Farmacia").font(.subheadline.bold())
                        Text("\(farmacia.indirizzo), \(farmacia.comune)").font(.subheadline)
                        if let quanto { Text(quanto).font(.caption) }
                        Text(testi.mappa).font(.caption.bold()).foregroundStyle(Color.tappaCorpo)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: "map").foregroundStyle(.secondary)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(.systemBackground)))
            }
            .accessibilityElement(children: .combine)
            .accessibilityHint(testi.mappa)
        }
    }
}
