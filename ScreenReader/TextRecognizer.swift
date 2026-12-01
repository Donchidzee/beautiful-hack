import Vision

/// Reads the text on screen with Vision, on the iPhone.
nonisolated enum TextRecognizer {
    static func read(_ frame: Frame) async throws -> String {
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [Locale.Language(identifier: "it-IT")]
        let observations = try await request.perform(on: frame.pixels, orientation: frame.orientation)
        // Top to bottom, as people read: Vision measures from the bottom.
        return observations
            .sorted { $0.boundingBox.origin.y > $1.boundingBox.origin.y }
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
    }
}
