import AppIntents
import CoreDomain
import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct ReceiptConfirmationSnippetIntent: SnippetIntent {
    static let title: LocalizedStringResource = "Receipt Confirmation"

    @Parameter(title: "Draft ID", default: "") var draftID: String
    @Parameter(title: "Merchant", default: "") var merchant: String
    @Parameter(title: "Amount", default: "") var amount: String
    @Parameter(title: "Converted Amount") var convertedAmount: String?
    @Parameter(title: "Category", default: "") var categoryName: String
    @Parameter(title: "Symbol", default: "") var symbolName: String
    @Parameter(title: "Needs Verification", default: false) var needsVerification: Bool
    @Parameter(title: "Amount Value", default: "0") var amountString: String
    @Parameter(title: "Currency Code", default: "IDR") var currencyCode: String
    @Parameter(title: "Category Value", default: "others") var categoryRawValue: String
    @Parameter(title: "Captured At") var capturedAt: Date?
    @Parameter(title: "Thumbnail", supportedContentTypes: [.image]) var thumbnail: IntentFile?

    init() { }

    init(
        draftID: String,
        merchant: String,
        amount: String,
        convertedAmount: String? = nil,
        categoryName: String,
        symbolName: String,
        needsVerification: Bool,
        amountString: String,
        currencyCode: String,
        categoryRawValue: String,
        capturedAt: Date? = nil,
        thumbnail: IntentFile? = nil
    ) {
        self.draftID = draftID
        self.merchant = merchant
        self.amount = amount
        self.convertedAmount = convertedAmount
        self.categoryName = categoryName
        self.symbolName = symbolName
        self.needsVerification = needsVerification
        self.amountString = amountString
        self.currencyCode = currencyCode
        self.categoryRawValue = categoryRawValue
        self.capturedAt = capturedAt
        self.thumbnail = thumbnail
    }

    func perform() async throws -> some IntentResult & ShowsSnippetView {
        let isSaved = await ExpenseDraftStatusStore.isSaved(draftID)
        let draft = try ExpenseDraftFactory.makeTransaction(
            merchant: merchant,
            amountString: amountString,
            currencyCode: currencyCode,
            categoryRawValue: categoryRawValue,
            createdAt: capturedAt ?? Date(),
            isVerified: isSaved
        )
        let editURL = ExpenseDraftFactory.editURL(
            merchant: merchant,
            amountString: amountString,
            currencyCode: currencyCode,
            categoryRawValue: categoryRawValue
        )

        return .result(view: ReceiptConfirmationView(
            draftID: draftID,
            merchant: draft.merchantName,
            money: draft.money,
            convertedAmount: convertedAmount,
            category: draft.category,
            capturedAt: draft.createdAt,
            needsVerification: needsVerification,
            isSaved: isSaved,
            thumbnailData: thumbnail?.data,
            editURL: editURL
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
