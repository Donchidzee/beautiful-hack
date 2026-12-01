import SwiftUI

@main
struct ProssimaFermataApp: App {
    @StateObject private var live = ControlloLive()
    @StateObject private var chatbot = Chatbot()
    @StateObject private var profili = ProfiloStore()
    @StateObject private var mappa = MappaStudi()

    var body: some Scene {
        WindowGroup {
            RadiceView()
                .environmentObject(live)
                .environmentObject(chatbot)
                .environmentObject(profili)
                .environmentObject(mappa)
        }
    }
}

struct RadiceView: View {
    @EnvironmentObject private var live: ControlloLive
    @EnvironmentObject private var chatbot: Chatbot
    @EnvironmentObject private var profili: ProfiloStore
    @EnvironmentObject private var mappa: MappaStudi
    @State private var scheda = UserDefaults.standard.string(forKey: "schermata") ?? "strada"
    /// -guidaWidget YES opens «Tappa sulla schermata Home» (demo and checks).
    @State private var guidaWidget = UserDefaults.standard.bool(forKey: "guidaWidget")

    var body: some View {
        TabView(selection: $scheda) {
            StradaView()
                .tabItem { Label("La tua cura", systemImage: "tram.fill") }
                .tag("strada")
            ChatView()
                .tabItem { Label("Domande", systemImage: "bubble.left.and.bubble.right.fill") }
                .tag("chat")
            MappaView()
                .tabItem { Label(Contenuti.shared.mappa.tab, systemImage: "map.fill") }
                .tag("studi")
        }
        .onChange(of: mappa.apri) { _, apri in
            if apri { scheda = "studi"; mappa.apri = false }
        }
        .tint(.tappaCorpo)
        // The system's text size always applies, up to the largest accessibility sizes; «testo grande» only raises the floor.
        .dynamicTypeSize(profili.profilo.testoGrande ? .xxxLarge ... .accessibility5 : .xSmall ... .accessibility5)
        .fullScreenCover(isPresented: Binding(get: { !profili.profilo.completato }, set: { _ in })) {
            OnboardingView()
                .environmentObject(profili)
        }
        .task { await argomentiDiAvvio() }
        .sheet(isPresented: $guidaWidget) { GuidaWidget(stato: StatoWidget.carica()) }
    }

    /// Launch arguments for demos and checks: -avviaLive YES, -avanzaDopo 6, -domanda "…", -autotest YES, -cercaMappa "…", -profiloMalattia "…", -guidaWidget YES.
    private func argomentiDiAvvio() async {
        let d = UserDefaults.standard
        // -profiloMalattia "…": a demo profile with that illness (onboarding done), for screenshots and the jury demo.
        if let malattia = d.string(forKey: "profiloMalattia"), !malattia.isEmpty {
            var p = profili.profilo
            p.malattia = malattia
            p.malattiaInglese = nil
            p.completato = true
            profili.salva(p)
        }
        if d.bool(forKey: "autotest") {
            let errori = chatbot.autotest()
            let esito = "AUTOTEST \(chatbot.contenuti.prove.count - errori.count)/\(chatbot.contenuti.prove.count)\n" + errori.joined(separator: "\n")
            if let cartella = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                try? esito.write(to: cartella.appendingPathComponent("autotest.txt"), atomically: true, encoding: .utf8)
            }
            print(esito)
        }
        if d.bool(forKey: "avviaLive") { await live.avvia() }
        let secondi = d.double(forKey: "avanzaDopo")
        if secondi > 0 { live.prossimoPasso(traSecondi: secondi) }
        if let domanda = d.string(forKey: "domanda"), !domanda.isEmpty { chatbot.chiedi(domanda) }
        if let malattia = d.string(forKey: "cercaMappa"), !malattia.isEmpty { mappa.cerca(malattia); mappa.apri = true }
        if let scritto = d.string(forKey: "scriviMappa"), !scritto.isEmpty { mappa.apri = true }
    }
}

/// On every screen: Tappa is not a doctor; the doctor or the pharmacist; 112 in an emergency (rule 8).
struct Avvertenza: View {
    var compatta = false

    var body: some View {
        let chiama = URL(string: "tel:112")
        if compatta {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Tappa non è un medico: per ogni dubbio chiedi al medico o al farmacista.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let chiama { Link("Emergenza: 112", destination: chiama).font(.caption.bold()).foregroundStyle(.red) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                Label(Contenuti.shared.avvertenza, systemImage: "stethoscope")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if let chiama {
                    Link(destination: chiama) { Label("Chiama il 112", systemImage: "phone.fill") }
                        .font(.footnote.bold())
                        .foregroundStyle(.red)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
