import Foundation

public struct ParsedReceipt: Equatable, Sendable {
    /// Nil when the receipt exposes no merchant, e.g. bank transfer confirmations.
    public let merchantName: String?
    public let money: Money?
    /// Nil until `CategoryClassifier` runs; the text parser alone cannot categorize.
    public let category: ExpenseCategory?
    /// Weak OCR or conflicting totals: the snippet adds a verification hint instead of blocking the save.
    public let isLowConfidence: Bool

    public init(
        merchantName: String?,
        money: Money?,
        category: ExpenseCategory?,
        isLowConfidence: Bool
    ) {
        self.merchantName = merchantName
        self.money = money
        self.category = category
        self.isLowConfidence = isLowConfidence
    }
}
