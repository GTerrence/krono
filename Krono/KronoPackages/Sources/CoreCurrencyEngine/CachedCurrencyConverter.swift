import CoreDomain

/// Converts IDR amounts using only cached disk rates and bundled seed fallback (zero network calls).
public struct CachedCurrencyConverter: CurrencyConverting {
    private let storage: any RateStorage
    private let seed: ExchangeRates

    public init(storage: any RateStorage, seed: ExchangeRates = .bundledSeed) {
        self.storage = storage
        self.seed = seed
    }

    public func convert(_ money: Money, to target: CurrencyCode) throws -> CurrencyConversion {
        guard money.currency == .idr else {
            throw CurrencyStoreError.unsupportedSourceCurrency(money.currency)
        }

        let rates = storage.load()?.rates ?? seed
        guard let rate = rates.rate(for: target) ?? seed.rate(for: target) else {
            throw CurrencyStoreError.missingRate(target)
        }

        let converted = try Money(amount: money.amount * rate, currency: target)
        return CurrencyConversion(money: converted, publishedOn: rates.publishedOn)
    }
}
