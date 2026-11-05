import AppIntents
import CoreDomain
import CoreReceiptParser
import Foundation
import UniformTypeIdentifiers

struct LogScreenshotExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Screenshot Expense"
    static let description = IntentDescription("Reads a payment screenshot and logs its amount and merchant.")

    @Parameter(title: "Screenshot", supportedContentTypes: [.image]) var screenshot: IntentFile

    private static func formatted(_ money: Money) -> String {
        let amount = money.amount.formatted(
            .number
                .precision(.fractionLength(money.currency.minorUnitDigits))
                .locale(Locale(identifier: "id_ID"))
        )
        return "\(money.currency.symbol) \(amount)"
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let receipt = try await ReceiptScanner().scan(imageData: screenshot.data)
        guard let money = receipt.money else {
            return .result(dialog: "I couldn't find an amount in that screenshot.")
        }
        guard money.currency == .idr else {
            return .result(dialog: "Only IDR receipts are supported right now.")
        }

        let merchant = receipt.merchantName ?? "Unknown merchant"
        let category = (receipt.category ?? .others).displayName
        let verification = receipt.isLowConfidence ? " (please verify)" : ""
        return .result(dialog: "\(Self.formatted(money)) at \(merchant) · \(category)\(verification)")
    }
}
