import CoreDomain
import Foundation
import NaturalLanguage

/// On-device semantic distance between two words.
/// Returns nil when either word is missing from the embedding vocabulary.
protocol SemanticWordDistance: Sendable {
    func distance(between word: String, and other: String) async -> Double?
}

/// `NLEmbedding` is not Sendable, so the instance is owned privately by this actor
/// and never crosses an isolation boundary.
actor NLEmbeddingWordDistance: SemanticWordDistance {
    private let embedding: NLEmbedding?

    init(language: NLLanguage = .english) {
        embedding = NLEmbedding.wordEmbedding(for: language)
    }

    func distance(between word: String, and other: String) -> Double? {
        let word = word.lowercased()
        let other = other.lowercased()
        guard let embedding, embedding.contains(word), embedding.contains(other) else { return nil }
        let distance = embedding.distance(between: word, and: other)
        return distance >= 0 ? distance : nil
    }
}
