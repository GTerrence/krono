//
//  LedgerViewModel.swift
//  Krono
//

import CoreDomain
import Foundation
import Observation

@Observable
@MainActor
final class LedgerViewModel {
    private(set) var summaryState: FetchState<SpendingSummary> = .loading
    private(set) var sectionsState: FetchState<[LedgerDaySection]> = .loading
    private(set) var selectedMonth: Date
    private(set) var marketRateText: String?
    private(set) var selectedConversions: [Money] = []

    var selectedTransaction: CoreDomain.Transaction?
    var isMonthPickerPresented = false
    var selectedCurrency: CurrencyCode = .idr {
        didSet {
            guard selectedCurrency != oldValue, hasLoaded else { return }
            summaryTask?.cancel()
            summaryTask = Task { await rebuildSummary() }
        }
    }

    let calendar: Calendar

    private let transactionStore: TransactionStore
    private let currencyStore: any CurrencyConverting
    private let widgetReloader: (any WidgetTimelineReloading)?
    private let now: @Sendable () -> Date

    private var observationTask: Task<Void, Never>?
    private var summaryTask: Task<Void, Never>?
    private var sectionsTask: Task<Void, Never>?
    private var latestTransactions: [CoreDomain.Transaction] = []
    private var isSelectedTransactionNewDraft = false
    private var hasStartedInitialLoad = false
    private var hasLoaded = false

    var periodTitle: String {
        LedgerSnapshotBuilder.periodTitle(for: selectedMonth)
    }

    var currentMonth: Date {
        let today = now()
        return calendar.dateInterval(of: .month, for: today)?.start ?? today
    }

    var isFilteringNonCurrentMonth: Bool {
        !calendar.isDate(selectedMonth, equalTo: now(), toGranularity: .month)
    }

    var hasAnyTransactions: Bool {
        !latestTransactions.isEmpty
    }

    init(
        transactionStore: TransactionStore,
        currencyStore: any CurrencyConverting,
        widgetReloader: (any WidgetTimelineReloading)? = nil,
        selectedMonth: Date = Date(),
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.transactionStore = transactionStore
        self.currencyStore = currencyStore
        self.widgetReloader = widgetReloader
        self.selectedMonth = calendar.dateInterval(of: .month, for: selectedMonth)?.start ?? selectedMonth
        self.calendar = calendar
        self.now = now
    }

    isolated deinit {
        observationTask?.cancel()
        summaryTask?.cancel()
        sectionsTask?.cancel()
    }

    func load() async {
        guard !hasStartedInitialLoad else { return }
        hasStartedInitialLoad = true
        await fetchAndReload()
    }

    func retry() {
        Task {
            await performRetry()
        }
    }

    func selectMonth(_ month: Date) {
        let normalized = calendar.dateInterval(of: .month, for: month)?.start ?? month
        guard !calendar.isDate(normalized, equalTo: selectedMonth, toGranularity: .month) else { return }
        selectedMonth = normalized
        guard hasLoaded else { return }
        sectionsTask?.cancel()
        sectionsTask = Task { await rebuildSections() }
    }

    func resetToCurrentMonth() {
        selectMonth(now())
    }

    func selectTransaction(_ transaction: CoreDomain.Transaction, in section: LedgerDaySection) {
        isSelectedTransactionNewDraft = false
        selectedConversions = section.conversions[transaction.id] ?? []
        selectedTransaction = transaction
    }

    func handle(_ route: AppRoute) {
        switch route {
        case let .editExpenseDraft(draft):
            isMonthPickerPresented = false
            selectedConversions = []
            isSelectedTransactionNewDraft = true
            selectedTransaction = draft
        }
    }

    func makeEditTransactionViewModel(for transaction: CoreDomain.Transaction) -> EditTransactionViewModel {
        let preferredPreviewCurrency: CurrencyCode = selectedCurrency == .idr ? .eur : selectedCurrency
        return EditTransactionViewModel(
            transaction: transaction,
            conversions: selectedConversions,
            previewCurrency: preferredPreviewCurrency,
            marketRateText: marketRateText,
            repository: transactionStore.repository,
            currencyStore: currencyStore,
            widgetReloader: widgetReloader,
            isNewDraft: isSelectedTransactionNewDraft,
            calendar: calendar,
            now: now
        )
    }

    func onCalendarTap() {
        isMonthPickerPresented = true
    }

    private func performRetry() async {
        if hasLoaded {
            await reloadAll()
        } else {
            await fetchAndReload()
        }
    }

    private func startObservingTransactions() {
        guard observationTask == nil else { return }
        let store = transactionStore
        observationTask = Task { [weak self] in
            let updates = Observations { store.transactions }
            for await transactions in updates {
                guard let self, !Task.isCancelled else { break }
                applyUpdatedTransactions(transactions)
            }
        }
    }

    private func applyUpdatedTransactions(_ transactions: [CoreDomain.Transaction]) {
        guard transactions != latestTransactions else { return }
        latestTransactions = transactions
        guard hasLoaded else { return }

        summaryTask?.cancel()
        sectionsTask?.cancel()
        summaryTask = Task { await rebuildSummary() }
        sectionsTask = Task { await rebuildSections() }
    }

    private func fetchAndReload() async {
        summaryTask?.cancel()
        sectionsTask?.cancel()

        if summaryState.value == nil {
            summaryState = .loading
        }
        if sectionsState.value == nil {
            sectionsState = .loading
        }

        do {
            try await transactionStore.load()
            latestTransactions = transactionStore.transactions
            hasLoaded = true
            startObservingTransactions()
            await reloadAll()
        } catch {
            let content = ErrorStateContent(
                title: "Unable to Load Expenses",
                description: error.localizedDescription
            )
            summaryState = .error(content, summaryState.value)
            sectionsState = .error(content, sectionsState.value)
        }
    }

    private func reloadAll() async {
        summaryTask?.cancel()
        sectionsTask?.cancel()

        if summaryState.value == nil {
            summaryState = .loading
        }
        if sectionsState.value == nil {
            sectionsState = .loading
        }

        let summaryRebuild = Task { await rebuildSummary() }
        let sectionsRebuild = Task { await rebuildSections() }
        summaryTask = summaryRebuild
        sectionsTask = sectionsRebuild

        await summaryRebuild.value
        await sectionsRebuild.value
    }

    private func rebuildSummary() async {
        async let summary = LedgerSnapshotBuilder.buildSummary(
            from: latestTransactions,
            selectedCurrency: selectedCurrency,
            currencyStore: currencyStore,
            now: now(),
            calendar: calendar
        )
        async let rateText = LedgerSnapshotBuilder.buildMarketRateText(
            for: selectedCurrency,
            currencyStore: currencyStore
        )

        let (resolvedSummary, resolvedRateText) = await (summary, rateText)
        guard !Task.isCancelled else { return }
        summaryState = .loaded(resolvedSummary)
        marketRateText = resolvedRateText
    }

    private func rebuildSections() async {
        let sections = await LedgerSnapshotBuilder.buildSections(
            from: latestTransactions,
            selectedMonth: selectedMonth,
            currencyStore: currencyStore,
            now: now(),
            calendar: calendar
        )
        guard !Task.isCancelled else { return }
        sectionsState = .loaded(sections)
    }
}
