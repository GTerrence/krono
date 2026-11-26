//
//  ExpenseRow.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct ExpenseRow: View {
    let transaction: CoreDomain.Transaction
    var conversions: [Money] = []
    var preferredCurrency: CurrencyCode = .eur

    private var convertedMoney: Money? {
        let targetCurrency: CurrencyCode = preferredCurrency == .idr ? .eur : preferredCurrency
        return conversions.first { $0.currency == targetCurrency }
            ?? conversions.first { $0.currency == .eur }
            ?? conversions.first
    }

    private var timeText: String {
        transaction.createdAt.formatted(date: .omitted, time: .shortened)
    }

    var body: some View {
        HStack(spacing: KronoTheme.Spacing.md) {
            IconTile(
                systemImage: transaction.category.symbolName,
                tint: transaction.category.tint,
                size: .regular
            )

            VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
                Text(transaction.merchantName)
                    .kronoTextStyle(.headline)
                    .lineLimit(1)
                Text("\(timeText) • \(transaction.category.displayName)")
                    .kronoTextStyle(.footnote)
                    .foregroundStyle(Color.labelSecondary)
            }

            Spacer(minLength: KronoTheme.Spacing.sm)

            VStack(alignment: .trailing, spacing: KronoTheme.Spacing.xs) {
                CurrencyText(
                    amount: -transaction.money.amount,
                    currencyCode: transaction.money.currency.rawValue
                )
                if let convertedMoney {
                    Text(convertedMoney.formattedDisplay)
                        .kronoTextStyle(.footnote)
                        .foregroundStyle(Color.labelSecondary)
                }
            }
        }
        .padding(.horizontal, KronoTheme.Spacing.lg)
        .padding(.vertical, KronoTheme.Spacing.md)
    }
}
