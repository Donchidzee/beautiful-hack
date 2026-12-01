import SwiftUI

/// The widget's face, in the app's own look (Tappa, the four-step bar, the teal card): used by the home-screen widget
/// and by the guide's preview, so what the person sees in the guide is what they get.
struct WidgetDoveView: View {
    let stato: StatoWidget?
    var grande = false

    private var c: Contenuti { Contenuti.shared }

    var body: some View {
        if let s = stato, s.livello > 0 {
            let nome = s.malattia.prefix(1).uppercased() + s.malattia.dropFirst()
            if grande {
                // Medium: name and date on one line, the four-step bar with Tappa, the title, one line of detail.
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(nome).font(.subheadline.bold()).foregroundStyle(Color.tappaCorpo).lineLimit(1)
                        Spacer(minLength: 6)
                        Text(s.dataLeggibile).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    }
                    PassiBar(passi: DoveSiStudiaPassi.passi(c.doveSiStudia), attuale: s.livello - 1, mascotte: 20)
                    Text(s.titolo).font(.headline).foregroundStyle(Color.tappaTesto).lineLimit(1).minimumScaleFactor(0.8)
                    Text(s.frase).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(etichetta(s))
            } else {
                // Small: name, Tappa with four dots, the title, the date.
                VStack(alignment: .leading, spacing: 4) {
                    Text(nome).font(.caption.bold()).foregroundStyle(Color.tappaCorpo).lineLimit(2)
                    HStack(alignment: .center, spacing: 6) {
                        MascotteView(umore: .festa).frame(width: 34, height: 34)
                        Puntini(attuale: s.livello - 1)
                    }
                    Text(s.titolo).font(.subheadline.bold()).foregroundStyle(Color.tappaTesto).lineLimit(2).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Text(s.dataLeggibile).font(.caption2).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(etichetta(s))
            }
        } else {
            VStack(spacing: 8) {
                MascotteView(umore: .attesa).frame(width: grande ? 52 : 44, height: grande ? 52 : 44)
                Text(c.widget.vuoto).font(.caption.bold()).multilineTextAlignment(.center).foregroundStyle(Color.tappaTesto)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

extension WidgetDoveView {
    func etichetta(_ s: StatoWidget) -> String {
        "\(s.malattia). \(s.titolo). \(c.doveSiStudia.passi[s.livello - 1]), \(s.livello) di 4. \(s.frase)"
    }
}

/// Four dots for the small widget: filled up to the current step, like the home's bar.
private struct Puntini: View {
    let attuale: Int
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<4, id: \.self) { i in
                Circle()
                    .fill(i <= attuale ? Color.tappaCorpoChiaro : Color.lineaFutura)
                    .frame(width: i == attuale ? 11 : 8, height: i == attuale ? 11 : 8)
            }
        }
    }
}

/// The four steps of «Dove si studia» as the bar's steps (shared by the app's home and the widget).
enum DoveSiStudiaPassi {
    static func passi(_ t: DoveSiStudiaTesti) -> [PassoInfo] {
        t.passi.enumerated().map { PassoInfo(id: "\($0.offset)", breve: $0.element, titolo: $0.element, frase: "", umore: "festa", tappe: []) }
    }
}
