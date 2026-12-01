import SwiftUI

/// «Tappa sulla schermata Home»: what the widget is, a preview of it with the person's own data, and the steps to add it
/// on iPhone and on Android (for a family member with the other phone). Big text, numbered steps, the doctor at the end.
struct GuidaWidget: View {
    let stato: StatoWidget?
    @Environment(\.dismiss) private var chiudi
    private var t: WidgetTesti { Contenuti.shared.widget }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(t.guidaIntro).font(.body).fixedSize(horizontal: false, vertical: true)
                    Text(t.anteprima).font(.headline)
                    anteprima(grande: false)
                    anteprima(grande: true)
                    passi(t.iphoneTitolo, t.iphone, simbolo: "iphone")
                    passi(t.androidTitolo, t.android, simbolo: "candybarphone")
                    Label(t.nota, systemImage: "lock.shield").font(.footnote).foregroundStyle(.secondary)
                    Avvertenza()
                }
                .padding()
            }
            .navigationTitle(t.guidaTitolo)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Chiudi") { chiudi() } } }
        }
    }

    private func anteprima(grande: Bool) -> some View {
        // The size of a home-screen widget (small: square; medium: twice as wide), the content inside it.
        WidgetDoveView(stato: stato ?? .esempio, grande: grande)
            .padding(16)
            .frame(width: grande ? nil : 158, height: 158)
            .frame(maxWidth: grande ? .infinity : nil, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.tappaCorpo.opacity(0.12)))
            .accessibilityElement(children: .combine)
    }

    private func passi(_ titolo: String, _ elenco: [String], simbolo: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(titolo, systemImage: simbolo).font(.title3.bold())
            ForEach(Array(elenco.enumerated()), id: \.offset) { i, passo in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(i + 1)")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(Color.tappaCorpo))
                    Text(passo).font(.body).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.secondary.opacity(0.3)))
    }
}
