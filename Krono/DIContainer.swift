//
//  DIContainer.swift
//  Krono
//

import CoreCurrencyEngine
import CoreDomain
import CorePersistence
import Foundation

@MainActor
final class DIContainer {
    static let shared = DIContainer()

    lazy var currencyStore: CurrencyStore = {
        if let customCurrencyStore {
            return customCurrencyStore
        }

        let rateStorageURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: PersistenceStore.appGroupIdentifier)?
            .appending(path: KronoWidgetConstants.exchangeRatesFileName)
            ?? FileManager.default.temporaryDirectory.appending(path: KronoWidgetConstants.exchangeRatesFileName)

        return CurrencyStore(
            source: FrankfurterAPIClient(),
            storage: FileRateStorage(fileURL: rateStorageURL)
        )
    }()

    private let customCurrencyStore: CurrencyStore?
    private let widgetReloader: any WidgetTimelineReloading
    private var cachedRepository: (any TransactionRepositoryProtocol)?
    private var cachedTransactionStore: TransactionStore?
    private var repositoryMutationTask: Task<Void, Never>?

    isolated deinit {
        repositoryMutationTask?.cancel()
    }

    private init(
        transactionRepository: (any TransactionRepositoryProtocol)? = nil,
        currencyStore: CurrencyStore? = nil,
        widgetReloader: any WidgetTimelineReloading = SystemWidgetTimelineReloader()
    ) {
        cachedRepository = transactionRepository
        customCurrencyStore = currencyStore
        self.widgetReloader = widgetReloader

        if let transactionRepository {
            observeMutations(on: transactionRepository)
        }
    }

    func resolveTransactionRepository() throws -> any TransactionRepositoryProtocol {
        if let cachedRepository {
            return cachedRepository
        }

        let container = try PersistenceStore.makeContainer()
        let repository = TransactionRepository(container: container)
        cachedRepository = repository
        observeMutations(on: repository)
        return repository
    }

    func resolveTransactionStore() throws -> TransactionStore {
        if let cachedTransactionStore {
            return cachedTransactionStore
        }

        let store = try TransactionStore(repository: resolveTransactionRepository())
        cachedTransactionStore = store
        return store
    }

    func makeLedgerViewModel() throws -> LedgerViewModel {
        try LedgerViewModel(
            transactionStore: resolveTransactionStore(),
            currencyStore: currencyStore
        )
    }

    private func observeMutations(on repository: any TransactionRepositoryProtocol) {
        repositoryMutationTask?.cancel()
        let reloader = widgetReloader
        repositoryMutationTask = Task {
            let stream = await repository.changes()
            for await _ in stream {
                guard !Task.isCancelled else { break }
                reloader.reloadExpenseWidget()
            }
        }
    }
}

#if DEBUG
    extension DIContainer {
        static func previewLedgerViewModel(
            transactions: [CoreDomain.Transaction] = LedgerMockData.sections.flatMap(\.items),
            selectedMonth: Date = Date()
        ) -> LedgerViewModel {
            let (transactionStore, currencyStore) = makePreviewDependencies(transactions: transactions)
            return LedgerViewModel(
                transactionStore: transactionStore,
                currencyStore: currencyStore,
                selectedMonth: selectedMonth
            )
        }

        static func previewEditTransactionViewModel(
            transaction: CoreDomain.Transaction = LedgerMockData.sections[0].items[0],
            conversions: [Money] = LedgerMockData.sections[0].conversions[LedgerMockData.sections[0].items[0].id] ?? [],
            marketRateText: String? = LedgerMockData.marketRateText
        ) -> EditTransactionViewModel {
            let (transactionStore, currencyStore) = makePreviewDependencies(transactions: [transaction])
            return EditTransactionViewModel(
                transaction: transaction,
                conversions: conversions,
                marketRateText: marketRateText,
                repository: transactionStore.repository,
                currencyStore: currencyStore
            )
        }

        private static func makePreviewDependencies(
            transactions: [CoreDomain.Transaction]
        ) -> (TransactionStore, CurrencyStore) {
            let repository = PreviewTransactionRepository(transactions: transactions)
            let transactionStore = TransactionStore(repository: repository)
            let currencyStore = CurrencyStore(
                source: PreviewRateSource(),
                storage: PreviewRateStorage()
            )
            return (transactionStore, currencyStore)
        }
    }

    private actor PreviewTransactionRepository: TransactionRepositoryProtocol {
        private var storedTransactions: [CoreDomain.Transaction]
        private var changeContinuation: AsyncStream<Void>.Continuation?

        init(transactions: [CoreDomain.Transaction]) {
            storedTransactions = transactions.sorted { $0.createdAt > $1.createdAt }
        }

        isolated deinit {
            changeContinuation?.finish()
        }

        func changes() -> AsyncStream<Void> {
            changeContinuation?.finish()
            return AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
                changeContinuation = continuation
            }
        }

        func fetchTransactions(from startDate: Date?, to endDate: Date?) -> [CoreDomain.Transaction] {
            storedTransactions.filter { transaction in
                let matchesStart = startDate.map { transaction.createdAt >= $0 } ?? true
                let matchesEnd = endDate.map { transaction.createdAt < $0 } ?? true
                return matchesStart && matchesEnd
            }
        }

        func save(_ transaction: CoreDomain.Transaction) {
            if let index = storedTransactions.firstIndex(where: { $0.id == transaction.id }) {
                storedTransactions[index] = transaction
            } else {
                storedTransactions.append(transaction)
            }
            storedTransactions.sort { $0.createdAt > $1.createdAt }
            changeContinuation?.yield(())
        }

        func delete(id: UUID) {
            storedTransactions.removeAll { $0.id == id }
            changeContinuation?.yield(())
        }

        func mostRecentCategory(where matches: @Sendable (String) -> Bool) -> ExpenseCategory? {
            storedTransactions.first(where: { matches($0.merchantName) })?.category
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
