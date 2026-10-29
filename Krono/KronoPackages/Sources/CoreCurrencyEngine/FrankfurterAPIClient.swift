import CoreDomain
import Foundation

public enum CurrencyRateError: Error, Equatable {
    case httpStatus(Int)
    case unexpectedBase(String)
}

public struct FrankfurterAPIClient: CurrencyRateFetching {
    static let endpoint = URL(string: "https://api.frankfurter.dev/v1/latest?base=IDR&symbols=EUR,JPY,SGD,SEK")!

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchRates() async throws -> [CurrencyCode: Decimal] {
        let (data, response) = try await session.data(from: Self.endpoint)
        let statusCode = (response as? HTTPURLResponse)?.statusCode ?? -1
        guard (200 ..< 300).contains(statusCode) else {
            throw CurrencyRateError.httpStatus(statusCode)
        }

        let dto = try JSONDecoder().decode(FrankfurterResponseDTO.self, from: data)
        guard dto.base == CurrencyCode.idr.rawValue else {
            throw CurrencyRateError.unexpectedBase(dto.base)
        }

        var rates: [CurrencyCode: Decimal] = [.idr: 1]
        for (code, rate) in dto.rates {
            if let currency = CurrencyCode(rawValue: code) {
                rates[currency] = rate
            }
        }
        return rates
    }
}
