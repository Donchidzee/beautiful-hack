import SwiftUI
import WidgetKit

/// The home-screen widget: where a cure for the person's illness is studied, as the app last computed it (App Group).
/// No network, no data sent: it refreshes when the app computes «Dove si studia» again.
struct TappaDoveWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TappaDoveSiStudia", provider: Fornitore()) { voce in
            VistaWidget(voce: voce)
        }
        .configurationDisplayName(Contenuti.shared.widget.nome)
        .description(Contenuti.shared.widget.descrizione)
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct VoceWidget: TimelineEntry {
    let date: Date
    let stato: StatoWidget?
}

struct Fornitore: TimelineProvider {
    func placeholder(in context: Context) -> VoceWidget { VoceWidget(date: .now, stato: .esempio) }
    func getSnapshot(in context: Context, completion: @escaping (VoceWidget) -> Void) {
        completion(VoceWidget(date: .now, stato: context.isPreview ? (StatoWidget.carica() ?? .esempio) : StatoWidget.carica()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<VoceWidget>) -> Void) {
        completion(Timeline(entries: [VoceWidget(date: .now, stato: StatoWidget.carica())], policy: .never))
    }
}

struct VistaWidget: View {
    @Environment(\.widgetFamily) private var famiglia
    let voce: VoceWidget
    var body: some View {
        WidgetDoveView(stato: voce.stato, grande: famiglia == .systemMedium)
            .containerBackground(for: .widget) { Color.tappaCorpo.opacity(0.12) }
    }
}
