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
    let currencyConverter: any CurrencyConverting

    private let makeRepository: @Sendable () throws -> any TransactionRepositoryProtocol

    init(
        currencyPreferences: WidgetCurrencyPreferences = WidgetCurrencyPreferences(),
        currencyConverter: (any CurrencyConverting)? = nil,
        makeRepository: @escaping @Sendable () throws -> any TransactionRepositoryProtocol = {
            try TransactionRepository(container: PersistenceStore.makeContainer())
        }
    ) {
        self.currencyPreferences = currencyPreferences
        self.currencyConverter = currencyConverter
            ?? CachedCurrencyConverter(storage: SharedRateStorage.makeDefault())
        self.makeRepository = makeRepository
    }

    func resolveTransactionRepository() throws -> any TransactionRepositoryProtocol {
        try makeRepository()
    }

    func makeProvider() -> KronoProvider {
        KronoProvider(
            currencyPreferences: currencyPreferences,
            currencyConverter: currencyConverter,
            makeRepository: makeRepository
        )
    }
}
