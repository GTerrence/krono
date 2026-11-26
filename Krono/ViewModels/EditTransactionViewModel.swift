//
//  EditTransactionViewModel.swift
//  Krono
//

import CoreDomain
import Foundation
import Observation

@Observable
@MainActor
final class EditTransactionViewModel {
    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    private(set) var conversions: [Money]
    private(set) var errorMessage: String?
    private(set) var isSaving = false
    private(set) var marketRateText: String?

    var merchantName: String
    var amountText: String {
        didSet {
            guard amountText != oldValue else { return }
            refreshConversionsIfNeeded()
        }
    }

    var category: ExpenseCategory
    var previewCurrency: CurrencyCode {
        didSet {
            guard previewCurrency != oldValue else { return }
            refreshMarketRate()
        }
    }

    var isDeleteConfirmationPresented = false

    let isNewDraft: Bool

    private let transaction: CoreDomain.Transaction
    private let repository: any TransactionRepositoryProtocol
    private let currencyStore: (any CurrencyConverting)?
    private let widgetReloader: (any WidgetTimelineReloading)?
    private let calendar: Calendar
    private let now: () -> Date

    private var conversionTask: Task<Void, Never>?
    private var marketRateTask: Task<Void, Never>?

    var isErrorPresented: Bool {
        get { !(errorMessage ?? "").isEmpty }
        set {
            if !newValue {
                errorMessage = nil
            }
        }
    }

    var transactionCurrency: CurrencyCode {
        transaction.money.currency
    }

    var trimmedMerchantName: String {
        merchantName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var parsedAmount: Decimal? {
        Self.parseAmount(from: amountText)
    }

    var canSave: Bool {
        !trimmedMerchantName.isEmpty && (parsedAmount ?? 0) > 0
    }

    var previewCurrencyOptions: [CurrencyOption] {
        LedgerSnapshotBuilder.conversionCurrencies.map { currency in
            CurrencyOption(code: currency, title: currency.rawValue)
        }
    }

    var selectedPreviewConversion: Money? {
        conversions.first { $0.currency == previewCurrency }
    }

    var currentBaseMoney: Money? {
        guard let amount = parsedAmount,
              let money = try? Money(amount: amount, currency: transaction.money.currency)
        else {
            return nil
        }
        return money
    }

    var dateChipText: String {
        let createdAt = transaction.createdAt
        let time = createdAt.formatted(date: .omitted, time: .shortened)

        if calendar.isDateInToday(createdAt) {
            return "Today, \(time)"
        }
        if calendar.isDateInYesterday(createdAt) {
            return "Yesterday, \(time)"
        }

        let date = calendar.isDate(createdAt, equalTo: now(), toGranularity: .year)
            ? createdAt.formatted(.dateTime.month(.abbreviated).day())
            : createdAt.formatted(.dateTime.year().month(.abbreviated).day())
        return "\(date), \(time)"
    }

    init(
        transaction: CoreDomain.Transaction,
        conversions: [Money] = [],
        previewCurrency: CurrencyCode = .eur,
        marketRateText: String? = nil,
        repository: any TransactionRepositoryProtocol,
        currencyStore: (any CurrencyConverting)? = nil,
        widgetReloader: (any WidgetTimelineReloading)? = nil,
        isNewDraft: Bool = false,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() }
    ) {
        self.transaction = transaction
        self.conversions = conversions
        self.marketRateText = marketRateText
        self.repository = repository
        self.currencyStore = currencyStore
        self.widgetReloader = widgetReloader
        self.isNewDraft = isNewDraft
        self.calendar = calendar
        self.now = now

        merchantName = transaction.merchantName
        amountText = Self.formatEditableAmount(transaction.money.amount, currency: transaction.money.currency)
        category = transaction.category
        self.previewCurrency = LedgerSnapshotBuilder.conversionCurrencies.contains(previewCurrency)
            ? previewCurrency
            : .eur
    }

    isolated deinit {
        conversionTask?.cancel()
        marketRateTask?.cancel()
    }

    private static func formatEditableAmount(_ amount: Decimal, currency: CurrencyCode) -> String {
        amount.formatted(
            .number
                .locale(posixLocale)
                .grouping(.never)
                .precision(.fractionLength(currency.minorUnitDigits))
        )
    }

    private static func parseAmount(from text: String) -> Decimal? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        var normalized = ""
        normalized.reserveCapacity(trimmed.count)
        var sawSeparator = false

        for character in trimmed {
            if character.isASCII, character.isWholeNumber {
                normalized.append(character)
            } else if character == "." || character == "," {
                guard !sawSeparator else { return nil }
                sawSeparator = true
                normalized.append(".")
            } else {
                return nil
            }
        }

        guard !normalized.isEmpty, normalized != "." else { return nil }
        return Decimal(string: normalized, locale: posixLocale)
    }

    func save() async -> Bool {
        guard canSave, !isSaving, let amount = parsedAmount else { return false }
        isSaving = true
        defer { isSaving = false }

        do {
            let money = try Money(amount: amount, currency: transaction.money.currency)
            var updated = transaction
            updated.merchantName = trimmedMerchantName
            updated.money = money
            updated.category = category
            updated.isVerified = true
            try await repository.save(updated)
            widgetReloader?.reloadExpenseWidget()
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func delete() async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        defer { isSaving = false }

        do {
            try await repository.delete(id: transaction.id)
            widgetReloader?.reloadExpenseWidget()
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func clearError() {
        errorMessage = nil
    }

    func loadConversionsIfNeeded() async {
        guard let currencyStore else { return }
        if conversions.count < LedgerSnapshotBuilder.conversionCurrencies.count, let money = currentBaseMoney {
            conversions = await LedgerSnapshotBuilder.buildConversions(for: money, currencyStore: currencyStore)
        }
        marketRateText = await LedgerSnapshotBuilder.buildMarketRateText(
            for: previewCurrency,
            currencyStore: currencyStore
        )
    }

    private func refreshConversionsIfNeeded() {
        conversionTask?.cancel()
        guard let currencyStore, let money = currentBaseMoney else { return }

        conversionTask = Task {
            let updated = await LedgerSnapshotBuilder.buildConversions(
                for: money,
                currencyStore: currencyStore
            )
            guard !Task.isCancelled else { return }
            conversions = updated
        }
    }

    private func refreshMarketRate() {
        marketRateTask?.cancel()
        guard let currencyStore else { return }

        let target = previewCurrency
        marketRateTask = Task {
            let updated = await LedgerSnapshotBuilder.buildMarketRateText(
                for: target,
                currencyStore: currencyStore
            )
            guard !Task.isCancelled else { return }
            marketRateText = updated
        }
    }
}
