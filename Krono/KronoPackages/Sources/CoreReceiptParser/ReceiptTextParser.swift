import CoreDomain
import Foundation

enum ReceiptTextParser {
    static func parse(_ lines: [RecognizedLine]) -> ParsedReceipt {
        let extraction = ReceiptAmountExtractor.extract(from: lines)
        return ParsedReceipt(
            merchantName: MerchantNameExtractor.extract(from: lines),
            money: extraction.money,
            category: nil,
            isLowConfidence: extraction.isLowConfidence
        )
    }
}
