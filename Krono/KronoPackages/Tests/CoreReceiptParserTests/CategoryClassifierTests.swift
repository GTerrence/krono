import CoreDomain
@testable import CoreReceiptParser
import Testing

private actor MerchantMemory: MerchantCategoryMemory {
    private var categories: [String: ExpenseCategory] = [:]

    func remember(_ merchant: String, as category: ExpenseCategory) {
        categories[merchant] = category
    }

    func mostRecentCategory(forMerchant merchantName: String) -> ExpenseCategory? {
        categories[merchantName]
    }
}

private struct StubEmbedding: SemanticWordDistance {
    let distance: Double?

    func distance(between _: String, and _: String) -> Double? {
        distance
    }
}

@Test(arguments: [
    ("GoFood", ExpenseCategory.foodAndDrink),
    ("Kopi Kenangan", .foodAndDrink),
    ("JCO DONUTS n COFFEE SA JO", .foodAndDrink),
    ("ShopeeFood", .foodAndDrink),
    ("GoRide", .transport),
    ("grab", .transport),
    ("MRT Singapore", .transport),
    ("Parkir Hotel", .transport),
    ("INDOMARET", .shopping),
    ("tokopedia", .shopping),
    ("PLN Token", .bills),
    (" indihome ", .bills),
])
func classifiesByKeyword(merchant: String, expected: ExpenseCategory) async {
    let classifier = CategoryClassifier(embedding: StubEmbedding(distance: nil))
    let category = await classifier.classify(merchantName: merchant)
    #expect(category == expected)
}

@Test
func merchantMemoryOutranksKeywordsAndContext() async {
    let memory = MerchantMemory()
    await memory.remember("indomaret", as: .foodAndDrink)
    let classifier = CategoryClassifier(memory: memory, embedding: StubEmbedding(distance: nil))

    // Keyword rules would say .shopping and the context would say .foodAndDrink;
    // the user's own history must win either way.
    let category = await classifier.classify(merchantName: "INDOMARET", context: ["gofood"])
    #expect(category == .foodAndDrink)
}

@Test
func fallsBackThroughContextAndEmbedding() async {
    let noEmbedding = CategoryClassifier(embedding: StubEmbedding(distance: nil))

    // Merchant without keywords inherits the receipt's context (GoFood order, restaurant name).
    let viaContext = await noEmbedding.classify(merchantName: "Uncle Tetsu Cheesecake", context: ["ye gofood"])
    #expect(viaContext == .foodAndDrink)

    // Chrome lines never contribute keywords, and a missing merchant stays .others.
    let viaChrome = await noEmbedding.classify(merchantName: "Uncle Tetsu", context: ["E Split Bill"])
    #expect(viaChrome == .others)
    let noMerchant = await noEmbedding.classify(merchantName: nil, context: ["E Split Bill"])
    #expect(noMerchant == .others)

    // Tier 3: the nearest anchor within the threshold classifies, beyond it or out of
    // vocabulary does not.
    let near = CategoryClassifier(embedding: StubEmbedding(distance: 0.3))
    let viaEmbedding = await near.classify(merchantName: "Gourmet Kitchen")
    #expect(viaEmbedding == .foodAndDrink)

    let far =
        CategoryClassifier(embedding: StubEmbedding(distance: CategoryClassifier.defaultMaximumSemanticDistance + 0.01))
    let beyondThreshold = await far.classify(merchantName: "Gourmet Kitchen")
    #expect(beyondThreshold == .others)
}
