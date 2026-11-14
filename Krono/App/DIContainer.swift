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
    let transactionRepository: TransactionRepository
    let currencyStore: CurrencyStore

    init() throws {
        let container = try TransactionStore.makeContainer()
        transactionRepository = TransactionRepository(container: container)

        let rateStorageURL = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: TransactionStore.appGroupIdentifier)?
            .appending(path: "exchange-rates.json")
            ?? FileManager.default.temporaryDirectory.appending(path: "exchange-rates.json")

        currencyStore = CurrencyStore(
            source: FrankfurterAPIClient(),
            storage: FileRateStorage(fileURL: rateStorageURL)
        )
    }

    init(transactionRepository: TransactionRepository, currencyStore: CurrencyStore) {
        self.transactionRepository = transactionRepository
        self.currencyStore = currencyStore
    }

    func makeLedgerViewModel() -> LedgerViewModel {
        LedgerViewModel(
            repository: transactionRepository,
            currencyStore: currencyStore
        )
    }
}

#if DEBUG
    extension DIContainer {
        static func preview(
            transactions: [CoreDomain.Transaction] = LedgerMockData.sections.flatMap(\.items)
        ) -> DIContainer {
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
            return DIContainer(
                transactionRepository: repository,
                currencyStore: currencyStore
            )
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
