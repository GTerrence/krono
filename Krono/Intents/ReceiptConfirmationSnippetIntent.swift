import AppIntents
import CoreDomain
import SwiftUI

struct ReceiptConfirmationSnippetIntent: SnippetIntent {
    static let title: LocalizedStringResource = "Receipt Confirmation"

    @Parameter(title: "Draft ID", default: "") var draftID: String
    @Parameter(title: "Merchant", default: "") var merchant: String
    @Parameter(title: "Amount", default: "") var amount: String
    @Parameter(title: "Category", default: "") var categoryName: String
    @Parameter(title: "Symbol", default: "") var symbolName: String
    @Parameter(title: "Needs Verification", default: false) var needsVerification: Bool
    @Parameter(title: "Amount Value", default: "0") var amountString: String
    @Parameter(title: "Currency Code", default: "IDR") var currencyCode: String
    @Parameter(title: "Category Value", default: "others") var categoryRawValue: String

    init() { }

    init(
        draftID: String,
        merchant: String,
        amount: String,
        categoryName: String,
        symbolName: String,
        needsVerification: Bool,
        amountString: String,
        currencyCode: String,
        categoryRawValue: String
    ) {
        self.draftID = draftID
        self.merchant = merchant
        self.amount = amount
        self.categoryName = categoryName
        self.symbolName = symbolName
        self.needsVerification = needsVerification
        self.amountString = amountString
        self.currencyCode = currencyCode
        self.categoryRawValue = categoryRawValue
    }

    func perform() async throws -> some IntentResult & ShowsSnippetView {
        let isSaved = await ExpenseDraftStatusStore.isSaved(draftID)
        return .result(view: ReceiptConfirmationView(
            draftID: draftID,
            merchant: merchant,
            amount: amount,
            categoryName: categoryName,
            symbolName: symbolName,
            needsVerification: needsVerification,
            amountString: amountString,
            currencyCode: currencyCode,
            categoryRawValue: categoryRawValue,
            isSaved: isSaved
        ))
    }
}

extension ExpenseCategory {
    nonisolated var symbolName: String {
        switch self {
        case .foodAndDrink: "fork.knife"
        case .transport: "car.fill"
        case .shopping: "bag.fill"
        case .bills: "doc.text.fill"
        case .others: "square.grid.2x2.fill"
        }
    }
}

private struct ReceiptConfirmationView: View {
    let draftID: String
    let merchant: String
    let amount: String
    let categoryName: String
    let symbolName: String
    let needsVerification: Bool
    let amountString: String
    let currencyCode: String
    let categoryRawValue: String
    let isSaved: Bool

    private var editURL: URL? {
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

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(categoryName, systemImage: symbolName)
                    if isSaved {
                        Spacer()
                        Label("Saved", systemImage: "checkmark.circle.fill")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)

                Text(merchant)
                    .font(.headline)

                Text(amount)
                    .font(.system(.title, design: .rounded).monospacedDigit())

                if needsVerification, !isSaved {
                    Text("Please verify this amount")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if !isSaved {
                HStack(spacing: 12) {
                    // NOTE: Workaround — a `Button(intent:)` inside a SnippetIntent keeps the
                    // Shortcuts modal open after execution even with `.foreground`. Using a URL
                    // `Link` hands off via SpringBoard so the app opens cleanly to edit.
                    if let editURL {
                        Link(destination: editURL) {
                            Label("Edit", systemImage: "pencil")
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }

                    Button(intent: SaveExpenseDraftIntent(
                        draftID: draftID,
                        merchant: merchant,
                        amountString: amountString,
                        currencyCode: currencyCode,
                        categoryRawValue: categoryRawValue
                    )) {
                        Label("Save", systemImage: "checkmark")
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }
}
