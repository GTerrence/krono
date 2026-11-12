//
//  LedgerView.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerView: View {
    @State private var selectedCurrency: CurrencyCode = .idr
    @State private var selectedTransaction: CoreDomain.Transaction?
    @State private var selectedConversions: [Money] = []

    let periodTitle: String
    let summary: SpendingSummary
    let sections: [LedgerDaySection]
    var marketRateText: String?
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
                        ExpenseDaySection(section: section) { transaction in
                            selectedConversions = section.conversions[transaction.id] ?? []
                            selectedTransaction = transaction
                        }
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
        .sheet(item: $selectedTransaction) { transaction in
            EditTransactionSheet(
                transaction: transaction,
                conversions: selectedConversions,
                marketRateText: marketRateText
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.canvasBackground)
        }
    }
}

#Preview {
    LedgerView(
        periodTitle: LedgerMockData.periodTitle,
        summary: LedgerMockData.summary,
        sections: LedgerMockData.sections,
        marketRateText: LedgerMockData.marketRateText
    )
}
