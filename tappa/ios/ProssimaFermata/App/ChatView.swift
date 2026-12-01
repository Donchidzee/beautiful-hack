import SwiftUI

/// «Chiedi a Tappa»: big ready-made questions first, short answers with their source, the doctor and 112 always visible.
struct ChatView: View {
    @EnvironmentObject private var chatbot: Chatbot
    @EnvironmentObject private var profili: ProfiloStore
    @State private var testo = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { lettore in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if chatbot.messaggi.isEmpty { benvenuto }
                            ForEach(chatbot.messaggi) { m in
                                Bolla(messaggio: m).id(m.id)
                                    .transition(.asymmetric(insertion: .opacity.combined(with: .offset(y: 14)), removal: .opacity))
                            }
                            if chatbot.staPensando {
                                HStack(spacing: 10) {
                                    VoltoTappa(umore: .pensiero).frame(width: 36, height: 36)
                                    Text("Ci penso…").foregroundStyle(.secondary)
                                    ProgressView()
                                }
                                .id("pensa")
                            }
                        }
                        .padding()
                        .animation(.easeOut(duration: 0.55), value: chatbot.messaggi.count)
                        .animation(.easeOut(duration: 0.4), value: chatbot.staPensando)
                    }
                    .onChange(of: chatbot.messaggi.count) { _, _ in
                        withAnimation { lettore.scrollTo(chatbot.messaggi.last?.id, anchor: .bottom) }
                    }
                    .onChange(of: chatbot.staPensando) { _, pensa in
                        if pensa { withAnimation { lettore.scrollTo("pensa", anchor: .bottom) } }
                    }
                }
                if !chatbot.messaggi.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(chatbot.contenuti.suggerimenti, id: \.self) { s in
                                Button(s) { chatbot.chiedi(s) }.buttonStyle(.bordered).font(.footnote)
                            }
                        }
                        .padding(.horizontal)
                    }
                    .padding(.top, 6)
                }
                HStack(spacing: 8) {
                    TextField("Scrivi la tua domanda", text: $testo, axis: .vertical)
                        .lineLimit(1...3)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.send)
                        .onSubmit(invia)
                    Button(action: invia) {
                        Image(systemName: "arrow.up.circle.fill").font(.largeTitle)
                    }
                    .accessibilityLabel("Invia")
                    .disabled(testo.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                Avvertenza(compatta: true).padding(.horizontal).padding(.bottom, 6)
            }
            .background(CalmaSfondo())
            .navigationTitle("Chiedi a Tappa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
        }
    }

    private var benvenuto: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                VoltoTappa(umore: .festa).frame(width: 84, height: 84).entrata(0)
                Text("Ciao, sono Tappa! Cosa vuoi sapere?").font(.title2.bold()).foregroundStyle(Color.inchiostro)
            }
            if let malattia = profili.profilo.malattia {
                Button {
                    chatbot.chiedi("C'è una cura per \(malattia)?" + (profili.profilo.regione.map { " Vivo in \($0)." } ?? ""))
                } label: {
                    Label("Cerca studi su \(malattia)", systemImage: "magnifyingglass").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.tappaCorpo)
            }
            ForEach(Array(chatbot.contenuti.suggerimenti.enumerated()), id: \.element) { i, s in
                Button { chatbot.chiedi(s) } label: {
                    HStack {
                        Text(s).multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .font(.body)
                    .padding(.vertical, 6)
                }
                .foregroundStyle(Color.inchiostro)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.white.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .buttonStyle(PressioneCalma())
                .entrata(2 + i)
            }
            Text("Oppure scrivi: «C'è una cura per…» e la tua regione. Cerco negli studi clinici aperti.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Label(chatbot.modelloDisponibile ? "Risposte dalle fonti ufficiali, con l'AI del telefono" : "Risposte dalle fonti ufficiali",
                  systemImage: "checkmark.seal")
                .font(.caption)
                .foregroundStyle(Color.tappaCorpo)
        }
    }

    private func invia() {
        chatbot.chiedi(testo)
        testo = ""
    }
}

private struct Bolla: View {
    @EnvironmentObject private var chatbot: Chatbot
    @EnvironmentObject private var mappa: MappaStudi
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
                VStack(alignment: .leading, spacing: 10) {
                    Text(messaggio.testo).fixedSize(horizontal: false, vertical: true).foregroundStyle(Color.inchiostro)
                        .padding(12).background(.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(.secondarySystemBackground)))
                Spacer(minLength: 16)
            }
        }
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
