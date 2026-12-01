import SwiftUI

/// «La tua cura»: one question, «A che punto è la cura?», one plain answer, one main button. Details stay folded.
struct StradaView: View {
    @EnvironmentObject private var live: ControlloLive
    @EnvironmentObject private var profili: ProfiloStore
    @State private var mostraIntanto = false
    private let c = Contenuti.shared

    private var reale: Viaggio? { Viaggi.recente(profili.profilo) }

    @State private var perTe = false

    var body: some View {
        let passo = c.passo(live.passo)
        let vero = reale
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    // One question, one answer: Tappa's eyes, the step in big type, one plain sentence.
                    VoltoTappa(umore: live.passo >= 3 ? .festa : (live.passo <= 1 ? .pensiero : .attesa))
                        .frame(width: 150, height: 150)
                        .entrata(0)
                    VStack(spacing: 10) {
                        Text(passo.titolo).font(.largeTitle.bold())
                        Text(vero.map(Viaggi.fraseTempo) ?? passo.frase).font(.title3)
                    }
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.inchiostro)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.9), value: live.passo)
                    .entrata(1)
                    PassiBar(passi: c.passi, attuale: live.passo, mascotte: 0)
                        .padding(.horizontal, 4)
                        .animation(.easeInOut(duration: 0.9), value: live.passo)
                        .entrata(2)

                    BottoneCalmo(titolo: c.intanto.titolo) { mostraIntanto = true }.entrata(3)

                    // Everything else is one row away.
                    Button { perTe = true } label: {
                        Tessera(icona: "person.fill.checkmark", titolo: "Per te" + (profili.profilo.malattia.map { ": \($0)" } ?? ""),
                                sotto: "Dove si studia, cure autorizzate, ospedali")
                    }
                    .buttonStyle(PressioneCalma())
                    .entrata(4)

                    Toggle(isOn: Binding(get: { live.attiva }, set: { accendi in
                        Task { if accendi { await live.avvia() } else { await live.ferma() } }
                    })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Avvisami quando cambia").font(.body.bold())
                            Text("Sulla schermata di blocco").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .tint(.tappaCorpo)
                    .padding(16)
                    .background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .entrata(5)
                    if let messaggio = live.messaggio {
                        Text(messaggio).font(.footnote).foregroundStyle(.secondary)
                    }

                    DisclosureGroup {
                        Dettagli(attuale: c.primaTappa(delPasso: live.passo))
                    } label: {
                        Text(c.dettagliTitolo).font(.body.bold()).foregroundStyle(Color.inchiostro)
                    }
                    .tint(.tappaCorpo)
                    .padding(16)
                    .background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Text(vero.map { "Approvata in Europa a \(Viaggio.data($0.date.europa)) · dati veri EMA e AIFA" } ?? "\(c.esempio.principioAttivo) · \(c.esempio.etichetta)")
                        .font(.footnote).foregroundStyle(Color.inchiostro.opacity(0.6))
                    Avvertenza()
                }
                .padding()
            }
            .background(CalmaSfondo())
            .navigationTitle("La tua cura")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Demo: passo successivo") { Task { await live.prossimoPasso() } }
                            .disabled(live.ultimoPasso)
                        Button("Demo: ricomincia") { Task { await live.ricomincia() } }
                        Divider()
                        Button("Rifai le domande iniziali") { profili.rifai() }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .tint(Color.inchiostro)
                    .accessibilityLabel("Menu demo")
                }
            }
            .sheet(isPresented: $mostraIntanto) { IntantoView() }
            .sheet(isPresented: $perTe) {
                NavigationStack {
                    ScrollView { PerTeCard().padding() }
                        .background(CalmaSfondo())
                        .navigationTitle("Per te").navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Chiudi") { perTe = false } } }
                }
            }
            .task(id: profili.profilo.malattia) {
                if let v = reale { await live.seguiReale(passo: Viaggi.passo(v), giorni: Viaggi.giorni(v)) }
            }
        }
    }
}

/// «Cosa posso fare intanto?»: the doctor, and three questions to bring to the visit.
private struct IntantoView: View {
    @Environment(\.dismiss) private var chiudi
    private let c = Contenuti.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(alignment: .top, spacing: 12) {
                        VoltoTappa(umore: .festa).frame(width: 64, height: 64)
                        Text(c.intanto.testo).font(.title3).fixedSize(horizontal: false, vertical: true)
                    }
                    Text("Domande da fare al medico").font(.headline)
                    ForEach(c.intanto.domande, id: \.self) { domanda in
                        Label(domanda, systemImage: "questionmark.bubble.fill")
                            .font(.body)
                            .foregroundStyle(.primary)
                    }
                    ShareLink(item: c.intanto.domande.map { "• \($0)" }.joined(separator: "\n")) {
                        Label("Condividi le domande", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.tappaCorpo)
                    .controlSize(.large)
                    Avvertenza()
                }
                .padding()
            }
            .navigationTitle(c.intanto.titolo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Chiudi") { chiudi() } } }
        }
    }
}

/// The eight official stops and the source, for whoever wants the details.
private struct Dettagli: View {
    let attuale: Int
    private let c = Contenuti.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(c.tappe.enumerated()), id: \.offset) { indice, info in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: indice < attuale ? "checkmark.circle.fill" : (indice == attuale ? "smallcircle.filled.circle.fill" : "circle"))
                        .foregroundStyle(indice <= attuale ? Color.tappaCorpo : Color.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(info.titolo).font(.subheadline.bold())
                        Text(info.testo).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            Text(c.riferimento.dettaglio).font(.footnote)
            if let fonte = URL(string: c.riferimento.fonte.url) {
                Link("Fonte: \(c.riferimento.fonte.nome)", destination: fonte).font(.footnote)
            }
        }
        .padding(.top, 8)
    }
}
