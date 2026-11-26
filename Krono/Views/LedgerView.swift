//
//  LedgerView.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct LedgerView: View {
    @Environment(DeepLinkHandler.self) private var deepLinkHandler: DeepLinkHandler?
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
                        periodFilterButton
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
                            sectionsEmptyState
                        }
                    ) { sections in
                        VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                            ForEach(sections) { section in
                                ExpenseDaySection(
                                    section: section,
                                    preferredCurrency: viewModel.selectedCurrency
                                ) { transaction in
                                    viewModel.selectTransaction(transaction, in: section)
                                }
                            }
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
                        Image(systemName: viewModel.isFilteringNonCurrentMonth ? "calendar.badge.clock" : "calendar")
                            .foregroundStyle(
                                viewModel.isFilteringNonCurrentMonth ? Color.brandPrimary : Color.labelPrimary
                            )
                    }
                    .accessibilityLabel("Filter by month")
                    .accessibilityValue(viewModel.periodTitle)
                }
            }
        }
        .task {
            await viewModel.load()
        }
        .onChange(of: deepLinkHandler?.pendingRoute, initial: true) { _, newRoute in
            guard newRoute != nil, let route = deepLinkHandler?.consumeRoute() else { return }
            viewModel.handle(route)
        }
        .sheet(isPresented: $viewModel.isMonthPickerPresented) {
            MonthPickerSheet(
                selectedMonth: viewModel.selectedMonth,
                currentMonth: viewModel.currentMonth,
                calendar: viewModel.calendar
            ) { month in
                viewModel.selectMonth(month)
            }
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.canvasBackground)
        }
        .sheet(item: $viewModel.selectedTransaction) { transaction in
            EditTransactionSheet(viewModel: viewModel.makeEditTransactionViewModel(for: transaction))
                .id(transaction.id)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.canvasBackground)
        }
    }

    private var periodFilterButton: some View {
        Button {
            viewModel.onCalendarTap()
        } label: {
            HStack(spacing: KronoTheme.Spacing.xs) {
                Text(viewModel.periodTitle)
                    .kronoTextStyle(.subheadline)
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(viewModel.isFilteringNonCurrentMonth ? Color.brandPrimary : Color.labelSecondary)
            .padding(.horizontal, KronoTheme.Spacing.md)
            .padding(.vertical, KronoTheme.Spacing.xs)
            .background(
                viewModel.isFilteringNonCurrentMonth
                    ? Color.brandPrimary.opacity(0.12)
                    : Color.cardSurface,
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(
                        viewModel.isFilteringNonCurrentMonth
                            ? Color.brandPrimary.opacity(0.35)
                            : Color.hairlineBorder,
                        lineWidth: 0.5
                    )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Selected month")
        .accessibilityValue(viewModel.periodTitle)
        .accessibilityHint("Opens month selector")
    }

    @ViewBuilder
    private var sectionsEmptyState: some View {
        if viewModel.hasAnyTransactions {
            DefaultEmptyStateView(
                systemImage: "calendar.badge.exclamationmark",
                title: "No Expenses in \(viewModel.periodTitle)",
                description: viewModel.isFilteringNonCurrentMonth
                    ? "No expenses were recorded during this month."
                    :
                    "No expenses were recorded during this month. Trigger Back Tap on a payment screenshot to log one.",
                actionTitle: viewModel.isFilteringNonCurrentMonth ? "Back to Current Month" : nil,
                action: viewModel.isFilteringNonCurrentMonth ? { viewModel.resetToCurrentMonth() } : nil
            )
        } else {
            DefaultEmptyStateView(
                systemImage: "tray",
                title: "No Expenses Yet",
                description: "Trigger Back Tap on a payment screenshot to log your first expense."
            )
        }
    }
}

#Preview("Populated") {
    LedgerView(viewModel: DIContainer.previewLedgerViewModel())
}

#Preview("Filtered Empty Month") {
    let previousMonth = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    LedgerView(viewModel: DIContainer.previewLedgerViewModel(selectedMonth: previousMonth))
}

#Preview("Empty") {
    LedgerView(viewModel: DIContainer.previewLedgerViewModel(transactions: []))
}
