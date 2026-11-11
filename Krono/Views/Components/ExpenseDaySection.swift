//
//  ExpenseDaySection.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerDaySection: Identifiable {
    let id: String
    let title: String
    let total: Money
    let items: [ExpenseRowItem]
}

struct ExpenseDaySection: View {
    let section: LedgerDaySection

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
                ForEach(Array(section.items.enumerated()), id: \.element.id) { index, item in
                    if index > 0 {
                        Divider()
                            .padding(.leading, 72)
                    }
                    ExpenseRow(item: item)
                }
            }
            .insetGroupedCard(padding: 0)
        }
    }
}
