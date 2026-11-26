import AppIntents
import CoreDomain
import CorePersistence
import CoreReceiptParser
import Foundation
import UIKit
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

    private static func makeThumbnail(from data: Data) -> IntentFile? {
        guard let cgImage = try? ImageDownsampler(maxPixelSize: 160).downsample(data),
              let jpegData = UIImage(cgImage: cgImage).jpegData(compressionQuality: 0.7)
        else {
            return nil
        }
        return IntentFile(data: jpegData, filename: "receipt-thumbnail.jpg", type: .jpeg)
    }

    func perform() async throws -> some IntentResult & ProvidesDialog & ShowsSnippetIntent {
        let repository = try await DIContainer.shared.resolveTransactionRepository()
        let parser = await DIContainer.shared.makeReceiptParser(repository: repository)
        let receipt = try await parser.scan(imageData: screenshot.data)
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
        let formattedAmount = Self.formatted(money)
        let targetCurrency = await DIContainer.shared.currencyPreferences.selectedCurrency
        let cachedConverter = await DIContainer.shared.cachedCurrencyConverter
        let convertedAmount = try? await cachedConverter.convert(money, to: targetCurrency).money.formattedDisplay
        let capturedAt = Date()
        let thumbnail = Self.makeThumbnail(from: screenshot.data)
        return .result(
            dialog: "Tap Save Expense to log \(formattedAmount).",
            snippetIntent: ReceiptConfirmationSnippetIntent(
                draftID: UUID().uuidString,
                merchant: merchantName,
                amount: formattedAmount,
                convertedAmount: convertedAmount,
                categoryName: category.displayName,
                symbolName: category.symbolName,
                needsVerification: receipt.isLowConfidence,
                amountString: money.amount.description,
                currencyCode: money.currency.rawValue,
                categoryRawValue: category.rawValue,
                capturedAt: capturedAt,
                thumbnail: thumbnail
            )
        )
    }
}
