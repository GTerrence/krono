//
//  EditTransactionSheet.swift
//  Krono
//

import CoreDomain
import Foundation
import SwiftUI

struct EditTransactionSheet: View {
    private enum DetailRowKind {
        case merchant
        case date

        var systemImage: String {
            switch self {
            case .merchant: "storefront.fill"
            case .date: "calendar"
            }
        }

        var tint: Color {
            switch self {
            case .merchant: .brandPrimary
            case .date: .green
            }
        }
    }

    @Environment(\.dismiss) private var dismiss

    @State private var merchantName: String
    @State private var amount: Decimal
    @State private var category: ExpenseCategory
    @State private var createdAt: Date
    @State private var baseCurrency: CurrencyCode
    @State private var autoConverts: Bool
    @State private var isDatePickerExpanded = false

    let transaction: CoreDomain.Transaction
    let conversions: [Money]
    var marketRateText: String?
    var onCancel: () -> Void
    var onSave: (CoreDomain.Transaction) -> Void
    var onDelete: (CoreDomain.Transaction.ID) -> Void

    private var isMerchantNameEmpty: Bool {
        merchantName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var updatedTransaction: CoreDomain.Transaction {
        CoreDomain.Transaction(
            id: transaction.id,
            merchantName: merchantName.trimmingCharacters(in: .whitespacesAndNewlines),
            money: (try? Money(amount: amount, currency: transaction.money.currency)) ?? transaction.money,
            category: category,
            createdAt: createdAt,
            isVerified: transaction.isVerified
        )
    }

    private var amountFormat: Decimal.FormatStyle {
        .number
            .locale(transaction.money.currency.formattingLocale)
            .precision(.fractionLength(transaction.money.currency.minorUnitDigits))
    }

    private var availableCurrencies: [CurrencyCode] {
        var currencies = [transaction.money.currency]
        for conversion in conversions where !currencies.contains(conversion.currency) {
            currencies.append(conversion.currency)
        }
        return currencies
    }

    private var currencyOptions: [CurrencyOption] {
        availableCurrencies.map { currency in
            CurrencyOption(code: currency, title: "\(currency.rawValue) (\(currency.symbol))")
        }
    }

    private var selectedCurrencyName: String {
        Locale.current.localizedString(forCurrencyCode: baseCurrency.rawValue) ?? baseCurrency.rawValue
    }

    private var selectedConversion: Money? {
        guard baseCurrency != transaction.money.currency else { return nil }
        return conversions.first { $0.currency == baseCurrency }
    }

    private var otherMonies: [Money] {
        var seen: Set<CurrencyCode> = [baseCurrency]
        return ([transaction.money] + conversions).filter { seen.insert($0.currency).inserted }
    }

    private var conversionTexts: [String] {
        otherMonies.enumerated().map { index, money in
            index == 0 ? "≈ \(money.formattedDisplay)" : money.formattedDisplay
        }
    }

    private var dateChipText: String {
        let time = createdAt.formatted(date: .omitted, time: .shortened)
        let calendar = Calendar.current

        if calendar.isDateInToday(createdAt) {
            return "Today, \(time)"
        }
        if calendar.isDateInYesterday(createdAt) {
            return "Yesterday, \(time)"
        }

        let date = calendar.isDate(createdAt, equalTo: .now, toGranularity: .year)
            ? createdAt.formatted(.dateTime.month(.abbreviated).day())
            : createdAt.formatted(.dateTime.year().month(.abbreviated).day())
        return "\(date), \(time)"
    }

    init(
        transaction: CoreDomain.Transaction,
        conversions: [Money] = [],
        marketRateText: String? = nil,
        onCancel: @escaping () -> Void = { },
        onSave: @escaping (CoreDomain.Transaction) -> Void = { _ in },
        onDelete: @escaping (CoreDomain.Transaction.ID) -> Void = { _ in }
    ) {
        self.transaction = transaction
        self.conversions = conversions
        self.marketRateText = marketRateText
        self.onCancel = onCancel
        self.onSave = onSave
        self.onDelete = onDelete
        _merchantName = State(initialValue: transaction.merchantName)
        _amount = State(initialValue: transaction.money.amount)
        _category = State(initialValue: transaction.category)
        _createdAt = State(initialValue: transaction.createdAt)
        _baseCurrency = State(initialValue: transaction.money.currency)
        _autoConverts = State(initialValue: true)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                    amountCard

                    section(title: "Details") {
                        detailsCard
                    }

                    section(title: "Currency & Multi-Rate") {
                        currencyCard
                    }

                    deleteButton
                }
                .padding(KronoTheme.Spacing.margin)
                .padding(.bottom, KronoTheme.Spacing.xl)
            }
            .background(Color.canvasBackground)
            .navigationTitle("Edit Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave(updatedTransaction)
                        dismiss()
                    }
                    .font(.kronoHeadline)
                    .disabled(isMerchantNameEmpty)
                }
            }
            .tint(Color.brandPrimary)
        }
    }

    private var amountCard: some View {
        VStack(spacing: KronoTheme.Spacing.sm) {
            Text("Amount Paid")
                .sectionHeaderStyle()

            HStack(alignment: .firstTextBaseline, spacing: KronoTheme.Spacing.sm) {
                Text(baseCurrency.symbol)
                    .kronoTextStyle(.heading3)
                    .foregroundStyle(Color.labelSecondary)

                if let selectedConversion {
                    Text(selectedConversion.amount.formattedAmount(code: baseCurrency.rawValue))
                        .kronoTextStyle(.numericHeroMobile)
                        .foregroundStyle(Color.labelPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                } else {
                    TextField("0", value: $amount, format: amountFormat)
                        .kronoTextStyle(.numericHeroMobile)
                        .foregroundStyle(Color.labelPrimary)
                        .multilineTextAlignment(.center)
                        .frame(width: 200)
                        .keyboardType(.decimalPad)
                }
            }
            .frame(maxWidth: .infinity)

            if !conversionTexts.isEmpty {
                Text(conversionTexts.joined(separator: " · "))
                    .kronoTextStyle(.footnote)
                    .foregroundStyle(Color.labelSecondary)
                    .lineLimit(1)
                    .padding(.horizontal, KronoTheme.Spacing.md)
                    .padding(.vertical, KronoTheme.Spacing.xs)
                    .background(Color.canvasBackground, in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
                    )
            }
        }
        .frame(maxWidth: .infinity)
        .insetGroupedCard()
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            DetailRow(
                systemImage: DetailRowKind.merchant.systemImage,
                tint: DetailRowKind.merchant.tint
            ) {
                TextField("Merchant", text: $merchantName)
                    .kronoTextStyle(.body)
                    .foregroundStyle(Color.labelPrimary)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)

                if !merchantName.isEmpty {
                    Button {
                        merchantName = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.labelSecondary)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear merchant")
                }
            }

            rowDivider

            DetailRow(
                systemImage: category.symbolName,
                tint: category.tint,
                title: "Category"
            ) {
                Menu {
                    ForEach(ExpenseCategory.allCases, id: \.self) { option in
                        Button {
                            category = option
                        } label: {
                            if option == category {
                                Label(option.displayName, systemImage: "checkmark")
                            } else {
                                Text(option.displayName)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: KronoTheme.Spacing.xs) {
                        Text(category.displayName)
                            .kronoTextStyle(.body)
                            .foregroundStyle(Color.labelPrimary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.labelTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            rowDivider

            DetailRow(
                systemImage: DetailRowKind.date.systemImage,
                tint: DetailRowKind.date.tint,
                title: "Date & Time"
            ) {
                Button {
                    withAnimation(.snappy) {
                        isDatePickerExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: KronoTheme.Spacing.xs) {
                        Text(dateChipText)
                            .kronoTextStyle(.subheadline)
                            .lineLimit(1)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .rotationEffect(.degrees(isDatePickerExpanded ? 180 : 0))
                    }
                    .foregroundStyle(Color.brandPrimary)
                    .padding(.horizontal, KronoTheme.Spacing.md)
                    .padding(.vertical, KronoTheme.Spacing.xs)
                    .background(Color.canvasBackground, in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
                    )
                }
                .buttonStyle(.plain)
            }

            if isDatePickerExpanded {
                rowDivider

                DatePicker(
                    "Date & Time",
                    selection: $createdAt,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
                .frame(maxWidth: .infinity)
                .padding(.horizontal, KronoTheme.Spacing.md)
                .padding(.bottom, KronoTheme.Spacing.sm)
            }
        }
        .insetGroupedCard(padding: 0)
    }

    private var currencyCard: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: KronoTheme.Spacing.md) {
                HStack {
                    Text("Base Currency")
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelPrimary)

                    Spacer()

                    Text("Selected: \(selectedCurrencyName)")
                        .kronoTextStyle(.caption1)
                        .foregroundStyle(Color.labelSecondary)
                }

                CurrencySelector(
                    options: currencyOptions,
                    selection: $baseCurrency,
                    isFullWidth: true
                )
            }
            .padding(KronoTheme.Spacing.md)

            Divider()

            HStack(spacing: KronoTheme.Spacing.md) {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
                    Text("Auto-convert")
                        .kronoTextStyle(.body)
                        .foregroundStyle(Color.labelPrimary)
                    Text("Updated hourly from Frankfurt feed")
                        .kronoTextStyle(.caption1)
                        .foregroundStyle(Color.labelSecondary)
                }

                Spacer(minLength: KronoTheme.Spacing.sm)

                Toggle("Auto-convert", isOn: $autoConverts)
                    .labelsHidden()
                    .tint(Color.green)
            }
            .padding(.horizontal, KronoTheme.Spacing.lg)
            .padding(.vertical, KronoTheme.Spacing.md)

            if let marketRateText {
                Divider()

                HStack {
                    Text("Market Rate")
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelSecondary)

                    Spacer()

                    Text(marketRateText)
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelPrimary)
                        .monospacedDigit()
                }
                .padding(.horizontal, KronoTheme.Spacing.lg)
                .padding(.vertical, KronoTheme.Spacing.md)
                .background(Color.canvasBackground.opacity(0.35))
            }
        }
        .insetGroupedCard(padding: 0)
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            onDelete(transaction.id)
            dismiss()
        } label: {
            Label("Delete Expense", systemImage: "trash")
                .kronoTextStyle(.headline)
                .foregroundStyle(Color.expense)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 50)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .insetGroupedCard(padding: 0)
    }

    private var rowDivider: some View {
        Divider()
            .padding(.leading, 60)
    }

    private func section(
        title: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
            Text(title)
                .sectionHeaderStyle()
                .padding(.horizontal, KronoTheme.Spacing.md)

            content()
        }
    }
}

#Preview("Light") {
    let section = LedgerMockData.sections[0]
    let transaction = section.items[0]

    EditTransactionSheet(
        transaction: transaction,
        conversions: section.conversions[transaction.id] ?? [],
        marketRateText: LedgerMockData.marketRateText
    )
    .preferredColorScheme(.light)
}

#Preview("Dark") {
    let section = LedgerMockData.sections[0]
    let transaction = section.items[0]

    EditTransactionSheet(
        transaction: transaction,
        conversions: section.conversions[transaction.id] ?? [],
        marketRateText: LedgerMockData.marketRateText
    )
    .preferredColorScheme(.dark)
}
