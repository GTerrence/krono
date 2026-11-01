import CoreDomain

/// The result of turning raw OCR lines into structured expense data.
struct ParsedReceipt: Equatable, Sendable {
    /// Best-effort merchant name; nil when the receipt exposes none (e.g. bank transfers).
    let merchantName: String?
    /// The winning amount candidate; nil when no credible amount was found.
    let money: Money?
    /// True when OCR confidence was weak or totals conflicted; the UI shows an extra
    /// verification hint on the confirmation snippet instead of blocking the save.
    let isLowConfidence: Bool
}
