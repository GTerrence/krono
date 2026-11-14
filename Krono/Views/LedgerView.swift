//
//  LedgerView.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerView: View {
    @State private var viewModel: LedgerViewModel

    var onCalendarTap: () -> Void = { }
    var onNewExpenseTap: () -> Void = { }

    init(
        viewModel: LedgerViewModel,
        onCalendarTap: @escaping () -> Void = { },
        onNewExpenseTap: @escaping () -> Void = { }
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onCalendarTap = onCalendarTap
        self.onNewExpenseTap = onNewExpenseTap
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Ledger")
                            .kronoTextStyle(.headingLarge)
                        Spacer()
                        Text(viewModel.periodTitle)
                            .kronoTextStyle(.subheadline)
                            .foregroundStyle(Color.labelSecondary)
                    }

                    FetchStateView(
                        state: viewModel.summaryState,
                        isEmpty: { _ in false },
                        retryAction: { viewModel.retry() }
                    ) { summary in
                        SpendingSummaryCard(summary: summary, selectedCurrency: $viewModel.selectedCurrency)
                    }

                    FetchStateView(
                        state: viewModel.sectionsState,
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
                    ) { sections in
                        VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                            ForEach(sections) { section in
                                ExpenseDaySection(section: section) { transaction in
                                    viewModel.selectTransaction(transaction, in: section)
                                }
                            }

                            Button(action: onNewExpenseTap) {
                                Label("New Expense Entry", systemImage: "plus.circle")
                            }
                            .buttonStyle(.kronoSecondary)
                        }
                    }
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
        .task {
            await viewModel.load()
        }
        .sheet(item: $viewModel.selectedTransaction) { transaction in
            EditTransactionSheet(
                transaction: transaction,
                conversions: viewModel.selectedConversions,
                marketRateText: viewModel.marketRateText
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.canvasBackground)
        }
    }
}

#Preview("Populated") {
    LedgerView(viewModel: DIContainer.preview().makeLedgerViewModel())
}

#Preview("Empty") {
    LedgerView(viewModel: DIContainer.preview(transactions: []).makeLedgerViewModel())
}
