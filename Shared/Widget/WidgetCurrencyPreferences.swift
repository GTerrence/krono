//
//  WidgetCurrencyPreferences.swift
//  KronoWidget
//

import CoreDomain
import CorePersistence
import Foundation

struct WidgetCurrencyPreferences: Sendable {
    private let suiteName: String
    private let storageKey: String

    var selectedCurrency: CurrencyCode {
        guard let rawValue = userDefaults.string(forKey: storageKey),
              let currency = CurrencyCode(rawValue: rawValue),
              CurrencyCode.foreignCurrencies.contains(currency)
        else {
            return .eur
        }
        return currency
    }

    private var userDefaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }

    init(
        suiteName: String = PersistenceStore.appGroupIdentifier,
        storageKey: String = KronoWidgetConstants.selectedCurrencyKey
    ) {
        self.suiteName = suiteName
        self.storageKey = storageKey
    }

    @discardableResult
    func cycleNext() -> CurrencyCode {
        let currencies = CurrencyCode.foreignCurrencies
        let current = selectedCurrency
        let currentIndex = currencies.firstIndex(of: current) ?? 0
        let nextIndex = (currentIndex + 1) % currencies.count
        let nextCurrency = currencies[nextIndex]
        userDefaults.set(nextCurrency.rawValue, forKey: storageKey)
        return nextCurrency
    }
}
