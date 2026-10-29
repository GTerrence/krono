import CoreDomain
import Foundation

public protocol CurrencyRateFetching: Sendable {
    func fetchRates() async throws -> [CurrencyCode: Decimal]
}
