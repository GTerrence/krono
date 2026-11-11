//
//  ExpenseRow.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct ExpenseRowItem: Identifiable, Hashable {
    let id: UUID
    let merchantName: String
    let time: String
    let category: ExpenseCategory
    let money: Money
    let convertedMoney: Money?
}

struct ExpenseRow: View {
    let item: ExpenseRowItem

    var body: some View {
        HStack(spacing: KronoTheme.Spacing.md) {
            CategoryIconTile(category: item.category)

            VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
                Text(item.merchantName)
                    .kronoTextStyle(.headline)
                    .lineLimit(1)
                Text("\(item.time) • \(item.category.displayName)")
                    .kronoTextStyle(.footnote)
                    .foregroundStyle(Color.labelSecondary)
            }

            Spacer(minLength: KronoTheme.Spacing.sm)

            VStack(alignment: .trailing, spacing: KronoTheme.Spacing.xs) {
                CurrencyText(amount: -item.money.amount, currencyCode: item.money.currency.rawValue)
                if let convertedMoney = item.convertedMoney {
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

private struct CategoryIconTile: View {
    let category: ExpenseCategory

    var body: some View {
        Image(systemName: category.symbolName)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(category.tint)
            .frame(width: 44, height: 44)
            .background(
                category.tint.opacity(0.15),
                in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.md, style: .continuous)
            )
    }
}
