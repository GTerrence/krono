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

    private var latestTransactions: [CoreDomain.Transaction] = []
    @ObservationIgnored private var selectedConversions: [Money] = []
    @ObservationIgnored private var observationTask: Task<Void, Never>?
    @ObservationIgnored private var summaryTask: Task<Void, Never>?
    @ObservationIgnored private var sectionsTask: Task<Void, Never>?
    @ObservationIgnored private var isSelectedTransactionNewDraft = false
    @ObservationIgnored private var hasStartedInitialLoad = false
    @ObservationIgnored private var hasLoaded = false

    var periodTitle: String {
        LedgerSnapshotBuilder.periodTitle(for: selectedMonth)
    }

    var currentMonth: Date {
        calendar.startOfMonth(for: now())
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
        self.selectedMonth = calendar.startOfMonth(for: selectedMonth)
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
        let normalized = calendar.startOfMonth(for: month)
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
        let preferredPreviewCurrency = selectedCurrency.previewCurrency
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

        _ = startRebuilds()
    }

    private func fetchAndReload() async {
        cancelRebuildsAndShowLoadingIfNeeded()

        do {
            try await transactionStore.load()
            latestTransactions = transactionStore.transactions
            hasLoaded = true
            startObservingTransactions()
            await awaitRebuilds()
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
        cancelRebuildsAndShowLoadingIfNeeded()
        await awaitRebuilds()
    }

    private func cancelRebuildsAndShowLoadingIfNeeded() {
        summaryTask?.cancel()
        sectionsTask?.cancel()

        if summaryState.value == nil {
            summaryState = .loading
        }
        if sectionsState.value == nil {
            sectionsState = .loading
        }
    }

    private func startRebuilds() -> (Task<Void, Never>, Task<Void, Never>) {
        summaryTask?.cancel()
        sectionsTask?.cancel()

        let summaryRebuild = Task { await rebuildSummary() }
        let sectionsRebuild = Task { await rebuildSections() }
        summaryTask = summaryRebuild
        sectionsTask = sectionsRebuild
        return (summaryRebuild, sectionsRebuild)
    }

    private func awaitRebuilds() async {
        let (summaryRebuild, sectionsRebuild) = startRebuilds()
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
