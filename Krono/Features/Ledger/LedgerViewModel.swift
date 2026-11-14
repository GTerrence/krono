//
//  LedgerViewModel.swift
//  Krono
//

import Combine
import CoreCurrencyEngine
import CoreDomain
import CorePersistence
import Foundation
import Observation
import SwiftData

@Observable
@MainActor
final class LedgerViewModel {
    typealias DependenciesFactory = @MainActor () throws -> (
        repository: TransactionRepository,
        currencyStore: CurrencyStore
    )

    private(set) var state: FetchState<LedgerViewData> = .loading
    private(set) var selectedMonth: Date

    var selectedCurrency: CurrencyCode = .idr {
        didSet {
            guard selectedCurrency != oldValue else { return }
            scheduleRebuild()
        }
    }

    private let dependenciesFactory: DependenciesFactory
    private let calendar: Calendar
    private let now: () -> Date

    private var repository: TransactionRepository?
    private var currencyStore: CurrencyStore?
    private var cancellable: AnyCancellable?
    private var rebuildTask: Task<Void, Never>?
    private var latestTransactions: [CoreDomain.Transaction] = []
    private var hasStarted = false

    init(
        selectedMonth: Date = Date(),
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() },
        dependenciesFactory: @escaping DependenciesFactory = { try LedgerViewModel.liveDependencies() }
    ) {
        self.selectedMonth = calendar.dateInterval(of: .month, for: selectedMonth)?.start ?? selectedMonth
        self.calendar = calendar
        self.now = now
        self.dependenciesFactory = dependenciesFactory
    }

    private static func liveDependencies() throws -> (repository: TransactionRepository, currencyStore: CurrencyStore) {
        let container = try TransactionStore.makeContainer()
        let repository = TransactionRepository(container: container)

        let rateStorageURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: TransactionStore.appGroupIdentifier)?
            .appending(path: "exchange-rates.json")
            ?? FileManager.default.temporaryDirectory.appending(path: "exchange-rates.json")

        let currencyStore = CurrencyStore(
            source: FrankfurterAPIClient(),
            storage: FileRateStorage(fileURL: rateStorageURL)
        )
        return (repository, currencyStore)
    }

    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        await loadAndSubscribe()
    }

    func retry() {
        Task {
            await loadAndSubscribe(forceReload: true)
        }
    }

    func selectMonth(_ month: Date) {
        let normalized = calendar.dateInterval(of: .month, for: month)?.start ?? month
        guard !calendar.isDate(normalized, equalTo: selectedMonth, toGranularity: .month) else { return }
        selectedMonth = normalized
        scheduleRebuild()
    }

    private func loadAndSubscribe(forceReload: Bool = false) async {
        if state.value == nil {
            state = .loading
        }

        do {
            if repository == nil || currencyStore == nil || forceReload {
                let dependencies = try dependenciesFactory()
                repository = dependencies.repository
                currencyStore = dependencies.currencyStore
                subscribe(to: dependencies.repository)
            }

            if let rebuildTask {
                await rebuildTask.value
            } else {
                await rebuildSnapshot()
            }
        } catch {
            state = .error(
                ErrorStateContent(
                    title: "Unable to Load Expenses",
                    description: error.localizedDescription
                ),
                state.value
            )
        }
    }

    private func subscribe(to repository: TransactionRepository) {
        cancellable = repository.transactionsPublisher
            .sink { [weak self] transactions in
                self?.latestTransactions = transactions
                self?.scheduleRebuild()
            }
    }

    private func scheduleRebuild() {
        guard currencyStore != nil else { return }
        rebuildTask?.cancel()
        rebuildTask = Task { [weak self] in
            await self?.rebuildSnapshot()
        }
    }

    private func rebuildSnapshot() async {
        guard let currencyStore else { return }
        let viewData = await LedgerSnapshotBuilder.build(
            transactions: latestTransactions,
            selectedMonth: selectedMonth,
            selectedCurrency: selectedCurrency,
            currencyStore: currencyStore,
            now: now(),
            calendar: calendar
        )
        guard !Task.isCancelled else { return }
        state = .loaded(viewData)
    }
}

#if DEBUG
    extension LedgerViewModel {
        static func preview(
            transactions: [CoreDomain.Transaction] = LedgerMockData.sections.flatMap(\.items)
        ) -> LedgerViewModel {
            LedgerViewModel(dependenciesFactory: {
                let config = ModelConfiguration(isStoredInMemoryOnly: true)
                let container = try ModelContainer(for: TransactionEntity.self, configurations: config)
                let repository = TransactionRepository(container: container)
                for transaction in transactions {
                    try repository.save(transaction)
                }

                let currencyStore = CurrencyStore(
                    source: PreviewRateSource(),
                    storage: PreviewRateStorage()
                )
                return (repository, currencyStore)
            })
        }
    }

    private struct PreviewRateSource: RateSource {
        func fetchRates() async throws -> ExchangeRates {
            .bundledSeed
        }
    }

    private struct PreviewRateStorage: RateStorage {
        func load() -> RateSnapshot? {
            RateSnapshot(rates: .bundledSeed, fetchedAt: Date())
        }

        func save(_: RateSnapshot) throws { }
    }
#endif
