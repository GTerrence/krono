import CoreDomain
@testable import CoreReceiptParser
import Foundation
import Testing

private struct NoEmbedding: SemanticWordDistance {
    func distance(between _: String, and _: String) -> Double? {
        nil
    }
}

private func recognizedLines(for name: String) async throws -> [RecognizedLine] {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "png"))
    let image = try ImageDownsampler().downsample(Data(contentsOf: url))
    return try await VisionTextRecognizer().recognizeText(in: image)
}

@Test(arguments: [
    ("gofood", "218.000"),
    ("m-bca", "92.200"),
    ("myBCA", "10,000.00"),
    ("ovo", "66.000"),
    ("shopee", "21.500"),
])
func recognizesAmountFromSample(name: String, expected: String) async throws {
    let lines = try await recognizedLines(for: name)
    #expect(lines.contains { $0.text.contains(expected) })
}

@Test(arguments: [
    ("gofood", Decimal(218_000), ExpenseCategory.foodAndDrink, "Tetsu"),
    ("m-bca", Decimal(92200), .others, "Transfer"),
    ("myBCA", Decimal(10000), .others, "Transfer"),
    ("ovo", Decimal(66000), .foodAndDrink, "DONUTS"),
    ("shopee", Decimal(21500), .foodAndDrink, "ShopeeFood"),
    ("with-back-tap", Decimal(41700), .others, "Transfer"),
])
func parsesAndClassifiesSampleReceipts(
    name: String,
    expectedAmount: Decimal,
    expectedCategory: ExpenseCategory,
    merchantFragment: String
) async throws {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "png"))
    let scanner: any ReceiptParsing = ReceiptScanner(classifier: CategoryClassifier(embedding: NoEmbedding()))
    let receipt = try await scanner.scan(imageData: Data(contentsOf: url))

    #expect(try Money(amount: expectedAmount, currency: .idr) == receipt.money)
    #expect(!receipt.isLowConfidence)
    #expect(receipt.category == expectedCategory)
    #expect(receipt.merchantName?.contains(merchantFragment) == true)
}
