import SwiftUI

/// The empty conversation: what to ask, and the questions to start from.
struct AssistantWelcome: View {
    let unavailableReason: String?
    let onAsk: (String) -> Void

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 8) {
                Image(systemName: "bubble.left.and.text.bubble.right")
                    .font(.system(size: 48))
                    .foregroundStyle(.tint)
                Text("Chiedi a FarmacoSicuro")
                    .font(.title2.bold())
                Text("Incolla un annuncio o l'indirizzo di un sito, o fai una domanda. Le risposte nascono sul tuo iPhone.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            VStack(spacing: 10) {
                ForEach(Suggestion.allCases) { suggestion in
                    Button {
                        onAsk(suggestion.question)
                    } label: {
                        Text(suggestion.question)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.large)
                }
            }
            if let unavailableReason {
                Label(unavailableReason, systemImage: "info.circle")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 32)
    }
}
