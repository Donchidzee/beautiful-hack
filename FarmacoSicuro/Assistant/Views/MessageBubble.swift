import SwiftUI

struct MessageBubble: View {
    let message: AssistantMessage
    let isWriting: Bool

    var body: some View {
        switch message.role {
        case .person:
            Text(message.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .foregroundStyle(.white)
                .background(Color.accentColor, in: .rect(cornerRadius: 20))
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.leading, 48)
        case .assistant:
            VStack(alignment: .leading, spacing: 10) {
                if let verdict = message.verdict {
                    VerdictCard(verdict: verdict)
                }
                if message.text.isEmpty {
                    if isWriting {
                        ProgressView()
                            .accessibilityLabel("Sto scrivendo la risposta")
                    }
                } else {
                    Text(LocalizedStringKey(message.text))
                        .textSelection(.enabled)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(.background.secondary, in: .rect(cornerRadius: 20))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, 32)
        }
    }
}
