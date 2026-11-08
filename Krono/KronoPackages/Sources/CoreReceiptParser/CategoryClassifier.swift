import CoreDomain
import Foundation

/// Tier-1 source of truth: the last category the user accepted for this merchant. Storage
/// implementations key on `ReceiptVocabulary.normalizedMerchant(_:)`.
public protocol MerchantCategoryMemory: Sendable {
    func mostRecentCategory(forMerchant merchantName: String) async -> ExpenseCategory?
}

/// Assigns one expense category in three tiers: merchant history, localized keywords, then
/// on-device word embeddings.
struct CategoryClassifier: Sendable {
    static let defaultMaximumSemanticDistance = 0.7

    /// Anchor words for the semantic tier; iteration order is deterministic.
    private static let anchors: [(category: ExpenseCategory, words: [String])] = [
        (.foodAndDrink, ["restaurant", "cafe", "coffee"]),
        (.transport, ["transit", "taxi", "bus"]),
        (.shopping, ["retail", "store", "market"]),
        (.bills, ["bill", "utility", "invoice"]),
    ]

    private let memory: (any MerchantCategoryMemory)?
    private let embedding: any SemanticWordDistance
    private let maximumSemanticDistance: Double

    init(
        memory: (any MerchantCategoryMemory)? = nil,
        embedding: any SemanticWordDistance = NLEmbeddingWordDistance(),
        maximumSemanticDistance: Double = Self.defaultMaximumSemanticDistance
    ) {
        self.memory = memory
        self.embedding = embedding
        self.maximumSemanticDistance = maximumSemanticDistance
    }

    func classify(merchantName: String?, context: [String] = []) async -> ExpenseCategory {
        let merchant = merchantName.map(ReceiptVocabulary.normalizedMerchant) ?? ""

        if !merchant.isEmpty, let remembered = await memory?.mostRecentCategory(forMerchant: merchant) {
            return remembered
        }

        if let keyword = keywordCategory(in: merchant) {
            return keyword
        }
        for line in context where !ReceiptVocabulary.isChromeLine(line) {
            if let keyword = keywordCategory(in: line) {
                return keyword
            }
        }

        for word in ReceiptVocabulary.tokens(in: merchant) {
            if let semantic = await semanticCategory(for: word) {
                return semantic
            }
        }
        return .others
    }

    private func keywordCategory(in text: String) -> ExpenseCategory? {
        ReceiptVocabulary.tokens(in: text)
            .lazy
            .compactMap { ReceiptVocabulary.categoryKeywords[$0] }
            .first
    }

    private func semanticCategory(for word: String) async -> ExpenseCategory? {
        var best: (category: ExpenseCategory, distance: Double)?
        for anchor in Self.anchors {
            for anchorWord in anchor.words {
                if let distance = await embedding.distance(between: word, and: anchorWord),
                   distance <= maximumSemanticDistance,
                   distance < best?.distance ?? .infinity
                {
                    best = (anchor.category, distance)
                }
            }
        }
        return best?.category
    }
}
