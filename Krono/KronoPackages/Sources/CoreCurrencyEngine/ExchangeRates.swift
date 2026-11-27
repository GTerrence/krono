import CoreDomain
import Foundation

/// How much of each currency one Indonesian rupiah buys on a given business day.
public struct ExchangeRates: Equatable, Sendable {
    private enum CodingKeys: String, CodingKey {
        case rates
        case publishedOn
    }

    /// Hand-picked offline fallback, not live rates.
    public static let bundledSeed = ExchangeRates(
        perIDR: [
            .eur: Decimal(string: "0.0000588")!,
            .jpy: Decimal(string: "0.00965")!,
            .sgd: Decimal(string: "0.0000867")!,
            .sek: Decimal(string: "0.000652")!,
        ],
        publishedOn: "2026-10-28"
    )

    public let perIDR: [CurrencyCode: Decimal]
    public let publishedOn: String

    public init(perIDR: [CurrencyCode: Decimal], publishedOn: String) {
        self.perIDR = perIDR
        self.publishedOn = publishedOn
    }

    public func rate(for currency: CurrencyCode) -> Decimal? {
        currency == .base ? 1 : perIDR[currency]
    }

    func convert(
        _ money: Money,
        to target: CurrencyCode,
        fallback: ExchangeRates? = nil
    ) throws -> CurrencyConversion {
        guard money.currency == .base else {
            throw CurrencyStoreError.unsupportedSourceCurrency(money.currency)
        }
        guard let rate = rate(for: target) ?? fallback?.rate(for: target) else {
            throw CurrencyStoreError.missingRate(target)
        }

        let converted = try Money(amount: money.amount * rate, currency: target)
        return CurrencyConversion(money: converted, publishedOn: publishedOn)
    }
}

extension ExchangeRates: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawRates = try container.decode([String: String].self, forKey: .rates)

        var rates: [CurrencyCode: Decimal] = [:]
        for (code, text) in rawRates {
            guard let currency = CurrencyCode(rawValue: code) else { continue }
            guard let value = Decimal(string: text, locale: .posix) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .rates,
                    in: container,
                    debugDescription: "Invalid rate for \(code): \(text)"
                )
            }
            rates[currency] = value
        }

        let publishedOn = try container.decode(String.self, forKey: .publishedOn)
        self.init(perIDR: rates, publishedOn: publishedOn)
    }

    /// Rates are written as decimal strings so the cache never round-trips through `Double`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let rawRates = Dictionary(uniqueKeysWithValues: perIDR.map { ($0.key.rawValue, $0.value.description) })
        try container.encode(rawRates, forKey: .rates)
        try container.encode(publishedOn, forKey: .publishedOn)
    }
}

public struct RateSnapshot: Equatable, Sendable, Codable {
    public let rates: ExchangeRates
    public let fetchedAt: Date

    public init(rates: ExchangeRates, fetchedAt: Date) {
        self.rates = rates
        self.fetchedAt = fetchedAt
    }

    /// A fetch time in the future (after a clock change) still counts as fresh.
    public func isFresh(at date: Date, ttl: TimeInterval) -> Bool {
        date.timeIntervalSince(fetchedAt) < ttl
    }
}
