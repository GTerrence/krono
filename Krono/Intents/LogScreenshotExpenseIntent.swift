import AppIntents
import CoreDomain
import CorePersistence
import CoreReceiptParser
import Foundation
import UniformTypeIdentifiers

struct LogScreenshotExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Screenshot Expense"
    static let description = IntentDescription("Reads a payment screenshot, confirms the expense, and saves it.")

    static var parameterSummary: some ParameterSummary {
        Summary("Log expense from \(\.$screenshot)") {
            \.$merchant
        }
    }

    @Parameter(
        title: "Screenshot",
        supportedContentTypes: [.image],
        inputConnectionBehavior: .connectToPreviousIntentResult
    ) var screenshot: IntentFile
    @Parameter(title: "Merchant", requestValueDialog: "What's the merchant?") var merchant: String?

    private static func formatted(_ money: Money) -> String {
        let amount = money.amount.formatted(
            .number
                .precision(.fractionLength(money.currency.minorUnitDigits))
                .locale(Locale(identifier: "id_ID"))
        )
        return "\(money.currency.symbol) \(amount)"
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let repository = try await DIContainer.shared.resolveTransactionRepository()
        let receipt = try await ReceiptScanner(merchantMemory: RepositoryMerchantCategoryMemory(repository: repository))
            .scan(imageData: screenshot.data)
        guard let money = receipt.money else {
            return .result(dialog: "I couldn't find an amount in that screenshot.")
        }
        guard money.currency == .idr else {
            return .result(dialog: "Only IDR receipts are supported right now.")
        }

        let merchantName: String = if let found = receipt.merchantName {
            found
        } else {
            try await $merchant.requestValue("What's the merchant?")
        }
        let category = receipt.category ?? .others
        try await requestConfirmation(
            actionName: .add,
            dialog: "Save this expense?",
            snippetIntent: ReceiptConfirmationSnippetIntent(
                merchant: merchantName,
                amount: Self.formatted(money),
                categoryName: category.displayName,
                symbolName: category.symbolName,
                needsVerification: receipt.isLowConfidence
            )
        )
        let transaction = Transaction(merchantName: merchantName, money: money, category: category, isVerified: true)
        try await repository.save(transaction)
        await DIContainer.shared.widgetReloader.reloadExpenseWidget()
        return .result(dialog: "Saved \(Self.formatted(money)) at \(merchantName).")
    }
}
