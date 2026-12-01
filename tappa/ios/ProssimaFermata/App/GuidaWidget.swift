import SwiftUI

/// «Tappa sulla tua Home»: one line on what the widget does, the widget itself with the person's data, three short
/// steps for this iPhone, one line on privacy, the doctor and the 112.
struct GuidaWidget: View {
    let stato: StatoWidget?
    @Environment(\.dismiss) private var chiudi
    private var t: WidgetTesti { Contenuti.shared.widget }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(t.guidaIntro)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    // The widget as it will look on the Home screen (the same view, the person's own data).
                    WidgetDoveView(stato: stato ?? .esempio, grande: true)
                        .padding(16)
                        .frame(height: 158)
                        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.tappaCorpo.opacity(0.12)))
                        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
                        .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: 18) {
                        ForEach(Array(t.iphone.enumerated()), id: \.offset) { i, passo in
                            HStack(alignment: .top, spacing: 14) {
                                Text("\(i + 1)")
                                    .font(.headline)
                                    .foregroundStyle(Color.tappaCorpo)
                                    .frame(width: 32, height: 32)
                                    .background(Circle().fill(Color.tappaCorpo.opacity(0.12)))
                                Text(passo)
                                    .font(.body)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(.top, 5)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }

                    Label(t.nota, systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Avvertenza(compatta: true)
                }
                .padding(20)
            }
            .navigationTitle(t.guidaTitolo)
            .navigationBarTitleDisplayMode(.large)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Chiudi") { chiudi() } } }
        }
    }
}
