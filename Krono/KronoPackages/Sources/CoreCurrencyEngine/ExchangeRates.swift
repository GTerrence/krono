import CoreDomain
import Foundation

/// How much of each currency one Indonesian rupiah buys, as published for a single business day.
///
/// The quote basis is always IDR, so it never appears in `perRupiah`; `rate(for:)` supplies it.
public struct ExchangeRates: Equatable, Sendable {
    private enum CodingKeys: String, CodingKey {
        case rates
        case publishedOn
    }

    /// Last-resort fallback so an expense can still be converted before any fetch succeeds.
    ///
    /// These are hand-picked reference rates, not live ones. They exist only to keep the
    /// offline path working; callers should label them as stale in the UI.
    public static let bundledSeed = ExchangeRates(
        perRupiah: [
            .eur: Decimal(string: "0.0000588")!,
            .jpy: Decimal(string: "0.00965")!,
            .sgd: Decimal(string: "0.0000867")!,
            .sek: Decimal(string: "0.000652")!,
        ],
        publishedOn: "2026-10-28"
    )

    public let perRupiah: [CurrencyCode: Decimal]

    /// Business day the rates apply to, in the provider's format (for example `2026-10-28`).
    public let publishedOn: String

    public init(perRupiah: [CurrencyCode: Decimal], publishedOn: String) {
        self.perRupiah = perRupiah
        self.publishedOn = publishedOn
    }

    /// Returns `nil` when the provider did not quote the currency.
    public func rate(for currency: CurrencyCode) -> Decimal? {
        currency == .idr ? 1 : perRupiah[currency]
    }
}

extension ExchangeRates: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawRates = try container.decode([String: String].self, forKey: .rates)

        var rates: [CurrencyCode: Decimal] = [:]
        for (code, text) in rawRates {
            guard let currency = CurrencyCode(rawValue: code) else { continue }
            guard let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .rates,
                    in: container,
                    debugDescription: "Invalid rate for \(code): \(text)"
                )
            }
            rates[currency] = value
        }

        try self.init(perRupiah: rates, publishedOn: container.decode(String.self, forKey: .publishedOn))
    }

    /// Rates are written as decimal strings so the cache never round-trips through `Double`.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        let rawRates = Dictionary(uniqueKeysWithValues: perRupiah.map { ($0.key.rawValue, $0.value.description) })
        try container.encode(rawRates, forKey: .rates)
        try container.encode(publishedOn, forKey: .publishedOn)
    }
}
