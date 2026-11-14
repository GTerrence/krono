//
//  LedgerView.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerView: View {
    @State private var viewModel: LedgerViewModel
    @State private var selectedTransaction: CoreDomain.Transaction?
    @State private var selectedConversions: [Money] = []

    var onCalendarTap: () -> Void = { }
    var onNewExpenseTap: () -> Void = { }

    init(
        viewModel: LedgerViewModel = LedgerViewModel(),
        onCalendarTap: @escaping () -> Void = { },
        onNewExpenseTap: @escaping () -> Void = { }
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onCalendarTap = onCalendarTap
        self.onNewExpenseTap = onNewExpenseTap
    }

    var body: some View {
        NavigationStack {
            FetchStateView(
                state: viewModel.state,
                retryAction: { viewModel.retry() },
                emptyContent: {
                    DefaultEmptyStateView(
                        systemImage: "tray",
                        title: "No Expenses Yet",
                        description: "Tap New Expense Entry or trigger Back Tap on a payment screenshot to log one.",
                        actionTitle: "New Expense Entry",
                        action: onNewExpenseTap
                    )
                }
            ) { data in
                ledgerContent(data)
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
        .task {
            await viewModel.start()
        }
        .sheet(item: $selectedTransaction) { transaction in
            EditTransactionSheet(
                transaction: transaction,
                conversions: selectedConversions,
                marketRateText: viewModel.state.value?.marketRateText
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.canvasBackground)
        }
    }

    private func ledgerContent(_ data: LedgerViewData) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Ledger")
                        .kronoTextStyle(.headingLarge)
                    Spacer()
                    Text(data.periodTitle)
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelSecondary)
                }

                SpendingSummaryCard(summary: data.summary, selectedCurrency: $viewModel.selectedCurrency)

                ForEach(data.sections) { section in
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
    }
}

#Preview("Populated") {
    LedgerView(viewModel: .preview())
}

#Preview("Empty") {
    LedgerView(viewModel: .preview(transactions: []))
}
