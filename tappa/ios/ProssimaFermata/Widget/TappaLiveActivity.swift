import ActivityKit
import SwiftUI
import WidgetKit

@main
struct TappaWidgetBundle: WidgetBundle {
    var body: some Widget {
        TappaLiveActivity()
        TappaDoveWidget()
    }
}

/// Tappa on the lock screen and in the Dynamic Island: where the cure is, in four steps, and the doctor.
struct TappaLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TappaAttributes.self) { context in
            SchermataDiBlocco(context: context)
                .activityBackgroundTint(Color.black.opacity(0.6))
                .activitySystemActionForegroundColor(Color.tappaCorpoChiaro)
        } dynamicIsland: { context in
            let c = Contenuti.shared
            let indice = min(max(context.state.passo, 0), c.passi.count - 1)
            let passo = c.passo(indice)
            let umore = Umore(rawValue: passo.umore) ?? .attesa
            return DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    Text(passo.titolo).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        PassiBar(passi: c.passi, attuale: indice, chiaro: true, mascotte: 30)
                        Text("Chiedi al tuo medico cosa cambia per te.").font(.caption.bold())
                    }
                }
            } compactLeading: {
                MascotteView(umore: umore).frame(width: 24, height: 24)
            } compactTrailing: {
                Text(passo.breve).font(.caption.bold()).foregroundStyle(Color.tappaCorpoChiaro)
            } minimal: {
                MascotteView(umore: umore).frame(width: 22, height: 22)
            }
            .keylineTint(Color.tappaCorpoChiaro)
        }
    }
}

struct SchermataDiBlocco: View {
    let context: ActivityViewContext<TappaAttributes>

    var body: some View {
        let c = Contenuti.shared
        let indice = min(max(context.state.passo, 0), c.passi.count - 1)
        VStack(alignment: .leading, spacing: 6) {
            Text("La tua cura · \(context.attributes.principioAttivo)").font(.caption).foregroundStyle(.white.opacity(0.75))
            Text(c.passo(indice).titolo).font(.title3.bold()).foregroundStyle(.white)
            PassiBar(passi: c.passi, attuale: indice, chiaro: true, mascotte: 30)
            Text(indice >= 2 ? "Ok europeo \(Contenuti.mesi(daGiorni: context.state.giorni)) fa · chiedi al tuo medico" : "Chiedi al tuo medico")
                .font(.caption.bold())
                .foregroundStyle(.white)
            Text(context.attributes.etichetta).font(.caption2).foregroundStyle(.white.opacity(0.6))
        }
        .padding(14)
    }
}
