import SwiftUI

/// The field at the bottom of the conversation, above the keyboard.
struct MessageComposer: View {
    @Binding var text: String
    let isAnswering: Bool
    let onSend: () -> Void
    let onStop: () -> Void

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Fai una domanda o incolla un annuncio", text: $text, axis: .vertical)
                .lineLimit(1...5)
                .padding(.leading, 16)
                .padding(.vertical, 12)
            Button(isAnswering ? "Ferma la risposta" : "Invia", systemImage: isAnswering ? "stop.fill" : "arrow.up") {
                isAnswering ? onStop() : onSend()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.circle)
            .disabled(!isAnswering && !canSend)
            .padding(6)
        }
        .glassEffect(in: .rect(cornerRadius: 24))
        .padding(.horizontal)
        .padding(.bottom, 8)
    }
}
