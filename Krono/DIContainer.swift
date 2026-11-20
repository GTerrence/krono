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
            .containerURL(forSecurityApplicationGroupIdentifier: TransactionStore.appGroupIdentifier)?
            .appending(path: "exchange-rates.json")
            ?? FileManager.default.temporaryDirectory.appending(path: "exchange-rates.json")

        return CurrencyStore(
            source: FrankfurterAPIClient(),
            storage: FileRateStorage(fileURL: rateStorageURL)
        )
    }()

    private let customCurrencyStore: CurrencyStore?
    private var cachedRepository: (any TransactionRepositoryProtocol)?

    private init(
        transactionRepository: (any TransactionRepositoryProtocol)? = nil,
        currencyStore: CurrencyStore? = nil
    ) {
        cachedRepository = transactionRepository
        customCurrencyStore = currencyStore
    }

    func resolveTransactionRepository() throws -> any TransactionRepositoryProtocol {
        if let cachedRepository {
            return cachedRepository
        }

        let container = try TransactionStore.makeContainer()
        let repository = TransactionRepository(container: container)
        cachedRepository = repository
        return repository
    }

    func makeLedgerViewModel() throws -> LedgerViewModel {
        try LedgerViewModel(
            repository: resolveTransactionRepository(),
            currencyStore: currencyStore
        )
    }
}

#if DEBUG
    extension DIContainer {
        static func previewLedgerViewModel(
            transactions: [CoreDomain.Transaction] = LedgerMockData.sections.flatMap(\.items),
            selectedMonth: Date = Date()
        ) -> LedgerViewModel {
            let (repository, currencyStore) = makePreviewDependencies(transactions: transactions)
            return LedgerViewModel(
                repository: repository,
                currencyStore: currencyStore,
                selectedMonth: selectedMonth
            )
        }

        static func previewEditTransactionViewModel(
            transaction: CoreDomain.Transaction = LedgerMockData.sections[0].items[0],
            conversions: [Money] = LedgerMockData.sections[0].conversions[LedgerMockData.sections[0].items[0].id] ?? [],
            marketRateText: String? = LedgerMockData.marketRateText
        ) -> EditTransactionViewModel {
            let (repository, currencyStore) = makePreviewDependencies(transactions: [transaction])
            return EditTransactionViewModel(
                transaction: transaction,
                conversions: conversions,
                marketRateText: marketRateText,
                repository: repository,
                currencyStore: currencyStore
            )
        }

        private static func makePreviewDependencies(
            transactions: [CoreDomain.Transaction]
        ) -> (any TransactionRepositoryProtocol, CurrencyStore) {
            let repository = PreviewTransactionRepository(transactions: transactions)
            let currencyStore = CurrencyStore(
                source: PreviewRateSource(),
                storage: PreviewRateStorage()
            )
            return (repository, currencyStore)
        }
    }

    private actor PreviewTransactionRepository: TransactionRepositoryProtocol {
        private var storedTransactions: [CoreDomain.Transaction]
        private var continuations: [UUID: AsyncStream<[CoreDomain.Transaction]>.Continuation] = [:]

        init(transactions: [CoreDomain.Transaction]) {
            storedTransactions = transactions.sorted { $0.createdAt > $1.createdAt }
        }

        isolated deinit {
            for continuation in continuations.values {
                continuation.finish()
            }
        }

        func transactions() -> AsyncStream<[CoreDomain.Transaction]> {
            let id = UUID()
            let (stream, continuation) = AsyncStream<[CoreDomain.Transaction]>.makeStream()
            continuation.yield(storedTransactions)
            continuations[id] = continuation
            continuation.onTermination = { [weak self] _ in
                Task { await self?.removeContinuation(id: id) }
            }
            return stream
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
            broadcast()
        }

        func delete(id: UUID) {
            storedTransactions.removeAll { $0.id == id }
            broadcast()
        }

        func mostRecentCategory(where matches: @Sendable (String) -> Bool) -> ExpenseCategory? {
            storedTransactions.first(where: { matches($0.merchantName) })?.category
        }

        private func broadcast() {
            for continuation in continuations.values {
                continuation.yield(storedTransactions)
            }
        }

        private func removeContinuation(id: UUID) {
            continuations[id] = nil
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
