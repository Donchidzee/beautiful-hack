import AVFoundation

/// Reads answers aloud with the best Italian voice installed.
final class Speaker {
    private let synthesizer = AVSpeechSynthesizer()
    private let voice = AVSpeechSynthesisVoice.speechVoices()
        .filter { $0.language == "it-IT" }
        .max { $0.quality.rawValue < $1.quality.rawValue }

    func speak(_ text: String) {
        // Playback, so the answer is heard with the ringer off.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
