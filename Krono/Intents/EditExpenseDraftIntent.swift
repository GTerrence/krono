import AppIntents
import CoreDomain
import CorePersistence
import Foundation

/// NOTE: Workaround for SnippetIntent reloads. After `SaveExpenseDraftIntent` finishes,
/// iOS re-runs `ReceiptConfirmationSnippetIntent.perform()` with its original `@Parameter`
/// values. Tracking saved `draftID`s in memory lets the refreshed snippet switch to a "Saved"
/// state and prevents duplicate saves; assumes all intents run in the main app process.
@MainActor
enum ExpenseDraftStatusStore {
    private static var savedDraftIDs: Set<String> = []

    static func isSaved(_ draftID: String) -> Bool {
        !draftID.isEmpty && savedDraftIDs.contains(draftID)
    }

    static func markSaved(_ draftID: String) {
        guard !draftID.isEmpty else { return }
        savedDraftIDs.insert(draftID)
    }
}

enum ExpenseDraftFactory {
    nonisolated static func editURL(
        merchant: String,
        amountString: String,
        currencyCode: String,
        categoryRawValue: String
    ) -> URL? {
        var components = URLComponents()
        components.scheme = "krono"
        components.host = "edit-draft"
        components.queryItems = [
            URLQueryItem(name: "merchant", value: merchant),
            URLQueryItem(name: "amount", value: amountString),
            URLQueryItem(name: "currency", value: currencyCode),
            URLQueryItem(name: "category", value: categoryRawValue),
        ]
        return components.url
    }

    nonisolated static func makeTransaction(
        merchant: String,
        amountString: String,
        currencyCode: String,
        categoryRawValue: String,
        createdAt: Date = Date(),
        isVerified: Bool
    ) throws -> CoreDomain.Transaction {
        let currency = CurrencyCode(rawValue: currencyCode) ?? .idr
        let category = ExpenseCategory(rawValue: categoryRawValue) ?? .others
        let parsedAmount = Decimal(string: amountString, locale: Locale(identifier: "en_US_POSIX")) ?? .zero
        let money = try Money(amount: max(parsedAmount, .zero), currency: currency)
        return CoreDomain.Transaction(
            merchantName: merchant,
            money: money,
            category: category,
            createdAt: createdAt,
            isVerified: isVerified
        )
    }
}

struct SaveExpenseDraftIntent: AppIntent {
    static let title: LocalizedStringResource = "Save Expense"
    static let isDiscoverable = false

    @Parameter(title: "Draft ID", default: "") var draftID: String
    @Parameter(title: "Merchant", default: "") var merchant: String
    @Parameter(title: "Amount Value", default: "0") var amountString: String
    @Parameter(title: "Currency Code", default: "IDR") var currencyCode: String
    @Parameter(title: "Category Value", default: "others") var categoryRawValue: String
    @Parameter(title: "Captured At") var capturedAt: Date?

    init() { }

    init(
        draftID: String,
        merchant: String,
        amountString: String,
        currencyCode: String,
        categoryRawValue: String,
        capturedAt: Date? = nil
    ) {
        self.draftID = draftID
        self.merchant = merchant
        self.amountString = amountString
        self.currencyCode = currencyCode
        self.categoryRawValue = categoryRawValue
        self.capturedAt = capturedAt
    }

    func perform() async throws -> some IntentResult {
        if await ExpenseDraftStatusStore.isSaved(draftID) {
            return .result()
        }

        let transaction = try ExpenseDraftFactory.makeTransaction(
            merchant: merchant,
            amountString: amountString,
            currencyCode: currencyCode,
            categoryRawValue: categoryRawValue,
            createdAt: capturedAt ?? Date(),
            isVerified: true
        )
        let repository = try await DIContainer.shared.resolveTransactionRepository()
        try await repository.save(transaction)
        await DIContainer.shared.widgetReloader.reloadExpenseWidget()
        await ExpenseDraftStatusStore.markSaved(draftID)
        return .result()
    }
}
