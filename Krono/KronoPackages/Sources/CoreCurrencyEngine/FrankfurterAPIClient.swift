import CoreDomain
import CoreNetworking
import Foundation

public enum CurrencyRateError: Error, Equatable {
    case unexpectedBase(String)
    case decoding
}

public struct FrankfurterAPIClient: CurrencyRateFetching {
    public static let productionBaseURL = URL(string: "https://api.frankfurter.dev")!

    static let appCurrencies: [CurrencyCode] = [.eur, .jpy, .sgd, .sek]

    private let baseURL: URL
    private let httpClient: HTTPClient

    public init(baseURL: URL = Self.productionBaseURL, httpClient: HTTPClient = HTTPClient()) {
        self.baseURL = baseURL
        self.httpClient = httpClient
    }

    public func fetchRates() async throws -> [CurrencyCode: Decimal] {
        let request = try HTTPRequest(
            baseURL: baseURL,
            path: "/v1/latest",
            queryItems: [
                URLQueryItem(name: "base", value: CurrencyCode.idr.rawValue),
                URLQueryItem(name: "symbols", value: Self.appCurrencies.map(\.rawValue).joined(separator: ",")),
            ]
        )

        let data = try await httpClient.send(request)
        let dto: FrankfurterResponseDTO
        do {
            dto = try JSONDecoder().decode(FrankfurterResponseDTO.self, from: data)
        } catch {
            throw CurrencyRateError.decoding
        }

        guard dto.base == CurrencyCode.idr.rawValue else {
            throw CurrencyRateError.unexpectedBase(dto.base)
        }

        // Frankfurter omits the base currency, so IDR has to be supplied for conversion.
        var rates: [CurrencyCode: Decimal] = [.idr: 1]
        for (code, rate) in dto.rates {
            if let currency = CurrencyCode(rawValue: code) {
                rates[currency] = rate
            }
        }
        return rates
    }
}
