//
//  LedgerView.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerView: View {
    @State private var viewModel: LedgerViewModel

    init(viewModel: LedgerViewModel) {
        _viewModel = State(initialValue: viewModel)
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
                                action: { viewModel.onNewExpenseTap() }
                            )
                        }
                    ) { sections in
                        VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                            ForEach(sections) { section in
                                ExpenseDaySection(section: section) { transaction in
                                    viewModel.selectTransaction(transaction, in: section)
                                }
                            }

                            Button {
                                viewModel.onNewExpenseTap()
                            } label: {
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
                    Button {
                        viewModel.onCalendarTap()
                    } label: {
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
    LedgerView(viewModel: DIContainer.previewLedgerViewModel())
}

#Preview("Empty") {
    LedgerView(viewModel: DIContainer.previewLedgerViewModel(transactions: []))
}
