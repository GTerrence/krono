import CoreDomain
import Foundation

struct ParsedReceipt: Equatable, Sendable {
    /// Nil when the receipt exposes no merchant, e.g. bank transfer confirmations.
    let merchantName: String?
    let money: Money?
    /// Weak OCR or conflicting totals: the snippet adds a verification hint instead of blocking the save.
    let isLowConfidence: Bool
}

enum ReceiptTextParser {
    static func parse(_ lines: [RecognizedLine]) -> ParsedReceipt {
        let extraction = ReceiptAmountExtractor.extract(from: lines)
        return ParsedReceipt(
            merchantName: MerchantNameExtractor.extract(from: lines),
            money: extraction.money,
            isLowConfidence: extraction.isLowConfidence
        )
    }
}
