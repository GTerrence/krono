//
//  ExpenseDaySection.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerDaySection: Identifiable, Equatable, Sendable, RedactedPlaceholderProviding {
    static var placeholder: LedgerDaySection {
        LedgerMockData.sections[0]
    }

    let id: String
    let title: String
    let total: Money
    let items: [CoreDomain.Transaction]
    let conversions: [CoreDomain.Transaction.ID: [Money]]
}

struct ExpenseDaySection: View {
    let section: LedgerDaySection
    var preferredCurrency: CurrencyCode = .eur
    var onItemTap: (CoreDomain.Transaction) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
            HStack {
                Text(section.title)
                    .sectionHeaderStyle()
                Spacer()
                Text(section.total.formattedDisplay)
                    .font(.system(.footnote, design: .rounded).monospacedDigit())
                    .foregroundStyle(Color.labelSecondary)
            }

            VStack(spacing: 0) {
                ForEach(Array(section.items.enumerated()), id: \.element.id) { index, transaction in
                    if index > 0 {
                        Divider()
                            .padding(.leading, 72)
                    }

                    Button {
                        onItemTap(transaction)
                    } label: {
                        ExpenseRow(
                            transaction: transaction,
                            conversions: section.conversions[transaction.id] ?? [],
                            preferredCurrency: preferredCurrency
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .insetGroupedCard(padding: 0)
        }
    }
}
