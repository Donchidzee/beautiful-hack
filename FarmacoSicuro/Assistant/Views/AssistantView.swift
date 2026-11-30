import SwiftUI

struct AssistantView: View {
    @State private var assistant = Assistant()

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        if assistant.messages.isEmpty {
                            AssistantWelcome(unavailableReason: assistant.unavailableReason) { assistant.send($0) }
                        }
                        ForEach(assistant.messages) { message in
                            MessageBubble(message: message, isWriting: assistant.isAnswering)
                                .id(message.id)
                        }
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: assistant.messages.last?.text) {
                    guard let last = assistant.messages.last else { return }
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            .safeAreaInset(edge: .bottom) {
                MessageComposer(text: $assistant.draft, isAnswering: assistant.isAnswering) {
                    assistant.send()
                } onStop: {
                    assistant.stop()
                }
            }
            .navigationTitle("Assistente")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle("Leggi ad alta voce", systemImage: "speaker.wave.2", isOn: $assistant.speaksAnswers)
                        .toggleStyle(.button)
                }
                if !assistant.messages.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Nuova conversazione", systemImage: "square.and.pencil") {
                            assistant.clear()
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    AssistantView()
}
