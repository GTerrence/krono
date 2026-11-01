import CoreGraphics
import Vision

public protocol TextRecognizing: Sendable {
    func recognizeText(in image: CGImage) async throws -> [RecognizedLine]
}

public struct VisionTextRecognizer: TextRecognizing {
    public init() { }

    public func recognizeText(in image: CGImage) async throws -> [RecognizedLine] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = [Locale.Language(identifier: "en-US")]

        let observations = try await request.perform(on: image)
        return observations.compactMap { observation in
            guard let candidate = observation.topCandidates(1).first else { return nil }
            return RecognizedLine(text: candidate.string, confidence: candidate.confidence)
        }
    }
}
