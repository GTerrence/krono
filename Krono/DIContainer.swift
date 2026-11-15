//
//  DIContainer.swift
//  Krono
//

import CoreCurrencyEngine
import CoreDomain
import CorePersistence
import Foundation
import SwiftData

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
    private var cachedRepository: TransactionRepository?

    private init(
        transactionRepository: TransactionRepository? = nil,
        currencyStore: CurrencyStore? = nil
    ) {
        cachedRepository = transactionRepository
        customCurrencyStore = currencyStore
    }

    func resolveTransactionRepository() throws -> TransactionRepository {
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
        ) -> (TransactionRepository, CurrencyStore) {
            let config = ModelConfiguration(isStoredInMemoryOnly: true)
            let container = try! ModelContainer(for: TransactionEntity.self, configurations: config)
            let repository = TransactionRepository(container: container)
            for transaction in transactions {
                try? repository.save(transaction)
            }

            let currencyStore = CurrencyStore(
                source: PreviewRateSource(),
                storage: PreviewRateStorage()
            )
            return (repository, currencyStore)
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
