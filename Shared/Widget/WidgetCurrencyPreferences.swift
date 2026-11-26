//
//  WidgetCurrencyPreferences.swift
//  KronoWidget
//

import CoreDomain
import CorePersistence
import Foundation

struct WidgetCurrencyPreferences: Sendable {
    static let supportedCurrencies: [CurrencyCode] = [.eur, .jpy, .sgd, .sek]

    private let suiteName: String
    private let storageKey: String

    var selectedCurrency: CurrencyCode {
        guard let rawValue = userDefaults.string(forKey: storageKey),
              let currency = CurrencyCode(rawValue: rawValue),
              Self.supportedCurrencies.contains(currency)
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
        let current = selectedCurrency
        let currentIndex = Self.supportedCurrencies.firstIndex(of: current) ?? 0
        let nextIndex = (currentIndex + 1) % Self.supportedCurrencies.count
        let nextCurrency = Self.supportedCurrencies[nextIndex]
        userDefaults.set(nextCurrency.rawValue, forKey: storageKey)
        return nextCurrency
    }
}
