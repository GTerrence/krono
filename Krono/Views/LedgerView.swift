//
//  LedgerView.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerView: View {
    @State private var selectedCurrency: CurrencyCode = .idr

    let periodTitle: String
    let summary: SpendingSummary
    let sections: [LedgerDaySection]
    var onCalendarTap: () -> Void = { }
    var onNewExpenseTap: () -> Void = { }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Ledger")
                            .kronoTextStyle(.headingLarge)
                        Spacer()
                        Text(periodTitle)
                            .kronoTextStyle(.subheadline)
                            .foregroundStyle(Color.labelSecondary)
                    }

                    SpendingSummaryCard(summary: summary, selectedCurrency: $selectedCurrency)

                    ForEach(sections) { section in
                        ExpenseDaySection(section: section)
                    }

                    Button(action: onNewExpenseTap) {
                        Label("New Expense Entry", systemImage: "plus.circle")
                    }
                    .buttonStyle(.kronoSecondary)
                }
                .padding(KronoTheme.Spacing.margin)
            }
            .background(Color.canvasBackground)
            .navigationTitle("Expenses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: onCalendarTap) {
                        Image(systemName: "calendar")
                    }
                }
            }
        }
    }
}

#Preview {
    LedgerView(
        periodTitle: LedgerMockData.periodTitle,
        summary: LedgerMockData.summary,
        sections: LedgerMockData.sections
    )
}
