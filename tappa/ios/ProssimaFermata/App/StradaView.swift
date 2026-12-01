import SwiftUI

/// «La tua cura»: one question, «A che punto è la cura?», one plain answer, one main button. Details stay folded.
struct StradaView: View {
    @EnvironmentObject private var live: ControlloLive
    @EnvironmentObject private var profili: ProfiloStore
    @State private var mostraIntanto = false
    private let c = Contenuti.shared

    private var reale: Viaggio? { Viaggi.recente(profili.profilo) }

    var body: some View {
        let passo = c.passo(live.passo)
        let vero = reale
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    PerTeCard()
                    Text(vero == nil ? "Come si segue una cura nuova" : "La cura più nuova per \(profili.profilo.malattia ?? "te")")
                        .font(.title2.bold()).padding(.top, 4)
                    Text(vero.map { "Approvata in Europa a \(Viaggio.data($0.date.europa)) · dati veri EMA e AIFA" } ?? "\(c.esempio.principioAttivo) · \(c.esempio.etichetta)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 14) {
                        Text(passo.titolo)
                            .font(.largeTitle.bold())
                            .fixedSize(horizontal: false, vertical: true)
                        PassiBar(passi: c.passi, attuale: live.passo, mascotte: 42)
                        Text(passo.frase)
                            .font(.title3)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(.systemBackground)))
                        if live.passo >= 2 {
                            Text(vero.map(Viaggi.fraseTempo) ?? c.fraseTempo())
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(18)
                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.tappaCorpo.opacity(0.10)))

                    Button {
                        mostraIntanto = true
                    } label: {
                        Text(c.intanto.titolo)
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.tappaCorpo)

                    Toggle(isOn: Binding(get: { live.attiva }, set: { accendi in
                        Task { if accendi { await live.avvia() } else { await live.ferma() } }
                    })) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Avvisami quando cambia").font(.body.bold())
                            Text("Sulla schermata di blocco").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .tint(.tappaCorpo)
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.secondary.opacity(0.3)))
                    if let messaggio = live.messaggio {
                        Text(messaggio).font(.footnote).foregroundStyle(.secondary)
                    }

                    DisclosureGroup {
                        Dettagli(attuale: c.primaTappa(delPasso: live.passo))
                    } label: {
                        Text(c.dettagliTitolo).font(.body.bold()).foregroundStyle(.primary)
                    }
                    .tint(.tappaCorpo)

                    Avvertenza()
                }
                .padding()
            }
            .navigationTitle("La tua cura")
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
                    .accessibilityLabel("Menu demo")
                }
            }
            .sheet(isPresented: $mostraIntanto) { IntantoView() }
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
                        MascotteView(umore: .festa).frame(width: 64, height: 64)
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
