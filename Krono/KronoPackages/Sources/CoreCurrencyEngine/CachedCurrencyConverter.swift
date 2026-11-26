import CoreDomain

public struct CachedCurrencyConverter: CurrencyConverting {
    private let storage: any RateStorage
    private let seed: ExchangeRates

    public init(storage: any RateStorage, seed: ExchangeRates = .bundledSeed) {
        self.storage = storage
        self.seed = seed
    }

    public func convert(_ money: Money, to target: CurrencyCode) throws -> CurrencyConversion {
        guard money.currency == .base else {
            throw CurrencyStoreError.unsupportedSourceCurrency(money.currency)
        }

        let rates = storage.load()?.rates ?? seed
        return try rates.convert(money, to: target, fallback: seed)
    }
}
