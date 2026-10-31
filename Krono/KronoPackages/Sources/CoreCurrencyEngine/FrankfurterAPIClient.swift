import CoreDomain
import Foundation

public enum CurrencyRateError: Error, Equatable {
    case unexpectedBase(String)
}

public struct FrankfurterAPIClient: RateSource {
    public static let productionBaseURL = URL(string: "https://api.frankfurter.dev")!

    static let appCurrencies: [CurrencyCode] = [.eur, .jpy, .sgd, .sek]

    private let baseURL: URL
    private let httpClient: HTTPClient

    public init(baseURL: URL = Self.productionBaseURL, httpClient: HTTPClient = HTTPClient()) {
        self.baseURL = baseURL
        self.httpClient = httpClient
    }

    public func fetchRates() async throws -> ExchangeRates {
        let request = try HTTPRequest(
            baseURL: baseURL,
            path: "/v1/latest",
            queryItems: [
                URLQueryItem(name: "base", value: CurrencyCode.idr.rawValue),
                URLQueryItem(name: "symbols", value: Self.appCurrencies.map(\.rawValue).joined(separator: ",")),
            ]
        )

        let dto = try await httpClient.send(request, as: FrankfurterResponseDTO.self)
        guard dto.base == CurrencyCode.idr.rawValue else {
            throw CurrencyRateError.unexpectedBase(dto.base)
        }

        // Frankfurter omits the base currency; `ExchangeRates` treats IDR as an implicit 1.
        var rates: [CurrencyCode: Decimal] = [:]
        for (code, rate) in dto.rates {
            if let currency = CurrencyCode(rawValue: code) {
                rates[currency] = rate
            }
        }
        return ExchangeRates(perRupiah: rates, publishedOn: dto.date)
    }
}
