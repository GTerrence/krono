import CoreDomain
import Foundation

/// Tier-1 source of truth: the most recent category the user accepted for a merchant.
/// Implementations (W2 CorePersistence) key their store on the normalized merchant name
/// that the classifier passes in — see `ReceiptVocabulary.normalizedMerchant(_:)`.
protocol MerchantCategoryMemory: Sendable {
    func mostRecentCategory(forMerchant merchantName: String) async -> ExpenseCategory?
}

/// Maps a parsed receipt onto a fixed expense category using three tiers in priority order:
/// 1. the user's own history for this merchant,
/// 2. localized merchant and receipt keywords,
/// 3. on-device word-embedding distance against category anchor words.
struct CategoryClassifier: Sendable {
    /// Embedding distances above this value are treated as unrelated.
    static let defaultMaximumSemanticDistance = 0.7

    /// Anchor words per category for the semantic fallback, checked in deterministic order.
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

    /// - Parameters:
    ///   - merchantName: Parsed merchant name, if any.
    ///   - context: Raw receipt line texts; chrome lines never contribute keywords.
    func classify(merchantName: String?, context: [String] = []) async -> ExpenseCategory {
        let merchant = merchantName.map(ReceiptVocabulary.normalizedMerchant) ?? ""

        // Tier 1: the user's own history for this merchant wins outright.
        if let remembered = await memory?.mostRecentCategory(forMerchant: merchant) {
            return remembered
        }

        // Tier 2: localized keywords in the merchant name, then anywhere on the receipt.
        if let keyword = keywordCategory(in: merchant) {
            return keyword
        }
        for line in context where !ReceiptVocabulary.isChromeLine(line) {
            if let keyword = keywordCategory(in: line) {
                return keyword
            }
        }

        // Tier 3: on-device semantic distance against category anchors.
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
