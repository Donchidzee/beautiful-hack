import Foundation
import FoundationModels
import Observation

/// The rules check links and ads, and Apple's on-device model explains: nothing leaves the iPhone.
@Observable
final class Assistant {
    /// Earlier messages sent with each question, to stay inside the on-device context.
    private static let remembered = 4
    private static let options = GenerationOptions(maximumResponseTokens: 300)
    /// A warning on screen counts as context for this long.
    private static let alertLifetime: TimeInterval = 3600

    private(set) var messages: [AssistantMessage] = []
    private(set) var isAnswering = false
    var draft = ""
    var speaksAnswers = false {
        didSet {
            if !speaksAnswers { speaker.stop() }
        }
    }

    private let speaker = Speaker()
    private var answer: Task<Void, Never>?

    /// Why Apple Intelligence can't answer, if it can't: answers are then written in advance.
    var unavailableReason: String? {
        switch SystemLanguageModel.default.availability {
        case .available: nil
        case .unavailable(.appleIntelligenceNotEnabled): "Per risposte su misura, attiva Apple Intelligence in Impostazioni."
        case .unavailable(.modelNotReady): "Apple Intelligence si sta preparando: intanto le risposte sono già scritte."
        case .unavailable: "Su questo iPhone le risposte sono già scritte, senza Apple Intelligence."
        }
    }

    func send(_ text: String? = nil) {
        let question = (text ?? draft).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isAnswering else { return }
        draft = ""
        speaker.stop()
        let verdict = Self.verdict(for: question)
        let history = Array(messages.suffix(Self.remembered))
        messages.append(AssistantMessage(role: .person, text: question))
        messages.append(AssistantMessage(role: .assistant, text: "", verdict: verdict))
        let reply = messages[messages.count - 1].id
        isAnswering = true
        answer = Task {
            await write(reply, to: question, verdict: verdict, history: history)
            isAnswering = false
        }
    }

    func stop() {
        answer?.cancel()
    }

    func clear() {
        stop()
        speaker.stop()
        messages = []
    }

    private func write(_ reply: UUID, to question: String, verdict: Verdict?, history: [AssistantMessage]) async {
        let written = Self.writtenAnswer(to: question, verdict: verdict)
        guard unavailableReason == nil else {
            finish(reply, with: written)
            return
        }
        let session = LanguageModelSession(instructions: AssistantInstructions.text)
        let prompt = AssistantInstructions.prompt(for: question, verdict: verdict, alert: Self.recentAlert, history: history)
        var text = ""
        do {
            for try await snapshot in session.streamResponse(to: prompt, options: Self.options) {
                text = snapshot.content
                update(reply, with: text)
            }
        } catch {
            // A stopped answer keeps what was written so far.
            if text.isEmpty { text = written }
        }
        finish(reply, with: text)
    }

    private func finish(_ reply: UUID, with text: String) {
        update(reply, with: text)
        if speaksAnswers { speaker.speak(text) }
    }

    private func update(_ reply: UUID, with text: String) {
        guard let index = messages.firstIndex(where: { $0.id == reply }) else { return }
        messages[index].text = text
    }

    /// The rules' verdict, when the question holds a site address or an ad.
    private static func verdict(for question: String) -> Verdict? {
        let verdict = RulesEngine.shared.check(question)
        return verdict.kind == .nothingFound && verdict.host == nil ? nil : verdict
    }

    private static var recentAlert: ProtectionAlert? {
        ProtectionStore.alerts.first { -$0.date.timeIntervalSinceNow < alertLifetime }
    }

    private static func writtenAnswer(to question: String, verdict: Verdict?) -> String {
        if let verdict { return verdict.summary }
        if let suggestion = Suggestion.allCases.first(where: { $0.question == question }) { return suggestion.writtenAnswer }
        return "Posso controllare un annuncio o un sito: incolla qui il testo o l'indirizzo. \(CareAdvice.text)"
    }
}
