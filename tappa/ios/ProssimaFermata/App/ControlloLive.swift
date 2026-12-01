import ActivityKit
import Foundation
import UIKit

/// Starts, moves and stops Tappa's Live Activity. Everything happens on the phone: no push token leaves it.
@MainActor
final class ControlloLive: ObservableObject {
    @Published private(set) var attiva = false
    @Published private(set) var passo: Int
    @Published var messaggio: String?
    private let contenuti: Contenuti
    private var activity: Activity<TappaAttributes>?
    /// Days since the European approval of the real treatment being followed (nil = the example).
    private var giorniReali: Int?
    @Published private(set) var reale = false

    /// Follow the real treatment found for the person's illness (EMA + AIFA open data).
    func seguiReale(passo nuovo: Int, giorni: Int) async {
        let cambiato = !reale || passo != nuovo || giorniReali != giorni
        reale = true
        giorniReali = giorni
        passo = nuovo
        if cambiato { await aggiornaAttivita(conAvviso: false) }
    }
    private var giorniOra: Int { giorniReali ?? contenuti.giorniDallOkEuropeo() }

    init(contenuti: Contenuti = .shared) {
        self.contenuti = contenuti
        passo = contenuti.esempio.passo
        if let esistente = Activity<TappaAttributes>.activities.first {
            activity = esistente
            passo = esistente.content.state.passo
            attiva = true
        }
    }

    var ultimoPasso: Bool { passo >= contenuti.passi.count - 1 }

    func avvia() async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            messaggio = "Le attività in tempo reale sono spente. Puoi accenderle nelle Impostazioni."
            return
        }
        for vecchia in Activity<TappaAttributes>.activities { await vecchia.end(nil, dismissalPolicy: .immediate) }
        // On the lock screen never the illness or a medicine: «Una cura nuova» is enough for the person who knows.
        let attributi = reale ? TappaAttributes(principioAttivo: "Una cura nuova", etichetta: "Dati EMA e AIFA")
                              : TappaAttributes(principioAttivo: contenuti.esempio.principioAttivo, etichetta: "Esempio simulato")
        let stato = TappaAttributes.ContentState(passo: passo, giorni: giorniOra)
        do {
            activity = try Activity.request(attributes: attributi, content: .init(state: stato, staleDate: nil), pushType: nil)
            attiva = true
            messaggio = nil
        } catch {
            messaggio = "Non riesco a mostrarla sulla schermata di blocco: \(error.localizedDescription)"
        }
    }

    /// Demo only: the example uses test data, so the next step is a menu item, not an official act.
    func prossimoPasso(conAvviso: Bool = false) async {
        guard !ultimoPasso else { return }
        passo += 1
        await aggiornaAttivita(conAvviso: conAvviso)
    }

    func ricomincia() async {
        passo = contenuti.esempio.passo
        await aggiornaAttivita(conAvviso: false)
    }

    func ferma() async {
        for attuale in Activity<TappaAttributes>.activities { await attuale.end(nil, dismissalPolicy: .immediate) }
        activity = nil
        attiva = false
    }

    /// For the demo: move to the next stop after a delay, also with the app in the background (the Dynamic Island
    /// then shows the alert). Uses a short background task, as any app may.
    func prossimoPasso(traSecondi secondi: Double) {
        let app = UIApplication.shared
        var compito: UIBackgroundTaskIdentifier = .invalid
        compito = app.beginBackgroundTask(withName: "tappa-demo") {
            app.endBackgroundTask(compito)
            compito = .invalid
        }
        Task {
            try? await Task.sleep(nanoseconds: UInt64(secondi * 1_000_000_000))
            await prossimoPasso(conAvviso: true)
            if compito != .invalid { app.endBackgroundTask(compito) }
        }
    }

    private func aggiornaAttivita(conAvviso: Bool) async {
        guard let activity else { return }
        let stato = TappaAttributes.ContentState(passo: passo, giorni: giorniOra)
        let contenuto = ActivityContent(state: stato, staleDate: nil)
        if conAvviso {
            let titolo = contenuti.passo(passo).titolo
            let avviso = AlertConfiguration(title: LocalizedStringResource(stringLiteral: "La tua cura: \(titolo)"),
                                            body: LocalizedStringResource(stringLiteral: "Chiedi al tuo medico cosa cambia per te."),
                                            sound: .default)
            await activity.update(contenuto, alertConfiguration: avviso)
        } else {
            await activity.update(contenuto)
        }
    }
}
