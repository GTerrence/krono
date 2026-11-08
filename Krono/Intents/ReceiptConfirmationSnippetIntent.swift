import AppIntents
import CoreDomain
import SwiftUI

struct ReceiptConfirmationSnippetIntent: SnippetIntent {
    static let title: LocalizedStringResource = "Receipt Confirmation"

    @Parameter(title: "Merchant", default: "") var merchant: String
    @Parameter(title: "Amount", default: "") var amount: String
    @Parameter(title: "Category", default: "") var categoryName: String
    @Parameter(title: "Symbol", default: "") var symbolName: String
    @Parameter(title: "Needs Verification", default: false) var needsVerification: Bool

    init() { }

    init(merchant: String, amount: String, categoryName: String, symbolName: String, needsVerification: Bool) {
        self.merchant = merchant
        self.amount = amount
        self.categoryName = categoryName
        self.symbolName = symbolName
        self.needsVerification = needsVerification
    }

    func perform() async throws -> some IntentResult & ShowsSnippetView {
        .result(view: ReceiptConfirmationView(
            merchant: merchant,
            amount: amount,
            categoryName: categoryName,
            symbolName: symbolName,
            needsVerification: needsVerification
        ))
    }
}

extension ExpenseCategory {
    var symbolName: String {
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
    let merchant: String
    let amount: String
    let categoryName: String
    let symbolName: String
    let needsVerification: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(categoryName, systemImage: symbolName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(merchant)
                .font(.headline)
            Text(amount)
                .font(.system(.title, design: .rounded).monospacedDigit())
            if needsVerification {
                Text("Please verify this amount")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }
}
