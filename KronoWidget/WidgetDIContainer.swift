//
//  WidgetDIContainer.swift
//  KronoWidget
//

import CoreCurrencyEngine
import CoreDomain
import CorePersistence
import Foundation

final class WidgetDIContainer: Sendable {
    static let shared = WidgetDIContainer()

    let currencyPreferences: WidgetCurrencyPreferences
    let rateStorage: any RateStorage

    private let makeRepository: @Sendable () throws -> any TransactionRepositoryProtocol

    init(
        currencyPreferences: WidgetCurrencyPreferences = WidgetCurrencyPreferences(),
        rateStorage: (any RateStorage)? = nil,
        makeRepository: @escaping @Sendable () throws -> any TransactionRepositoryProtocol = {
            try TransactionRepository(container: PersistenceStore.makeContainer())
        }
    ) {
        self.currencyPreferences = currencyPreferences
        self.rateStorage = rateStorage ?? FileRateStorage(fileURL: Self.defaultRateStorageURL())
        self.makeRepository = makeRepository
    }

    private static func defaultRateStorageURL() -> URL {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: PersistenceStore.appGroupIdentifier)?
            .appending(path: KronoWidgetConstants.exchangeRatesFileName)
            ?? FileManager.default.temporaryDirectory.appending(path: KronoWidgetConstants.exchangeRatesFileName)
    }

    func resolveTransactionRepository() throws -> any TransactionRepositoryProtocol {
        try makeRepository()
    }

    func makeProvider() -> KronoProvider {
        KronoProvider(
            currencyPreferences: currencyPreferences,
            rateStorage: rateStorage,
            makeRepository: makeRepository
        )
    }
}
