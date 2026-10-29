import CoreDomain
import Foundation

/// The seam between `CurrencyStore` and the network. The store depends on this so its TTL and
/// caching rules can be tested with a fake fetcher instead of a stubbed transport.
public protocol CurrencyRateFetching: Sendable {
    func fetchRates() async throws -> [CurrencyCode: Decimal]
}
