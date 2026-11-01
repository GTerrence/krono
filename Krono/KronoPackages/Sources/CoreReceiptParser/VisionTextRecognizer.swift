import CoreGraphics
import Vision

struct RecognizedLine: Equatable, Sendable {
    let text: String
    let confidence: Float
}

protocol TextRecognizing: Sendable {
    func recognizeText(in image: CGImage) async throws -> [RecognizedLine]
}

struct VisionTextRecognizer: TextRecognizing {
    func recognizeText(in image: CGImage) async throws -> [RecognizedLine] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = [Locale.Language(identifier: "en-US"), Locale.Language(identifier: "id-ID")]

        let observations = try await request.perform(on: image)
        return observations.compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            return RecognizedLine(text: candidate.string, confidence: candidate.confidence)
        }
    }
}
