import Foundation

/// Turns raw OCR lines into a `ParsedReceipt` by composing the amount and merchant
/// extractors. Stateless and Sendable, so AppIntents and the widget can share one.
struct ReceiptTextParser: Sendable {
    private let amountExtractor = ReceiptAmountExtractor()
    private let merchantExtractor = MerchantNameExtractor()

    func parse(_ lines: [RecognizedLine]) -> ParsedReceipt {
        let extraction = amountExtractor.extract(from: lines)
        return ParsedReceipt(
            merchantName: merchantExtractor.extract(from: lines),
            money: extraction.money,
            isLowConfidence: extraction.isLowConfidence
        )
    }
}
