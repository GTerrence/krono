import Foundation

/// Rates plus the moment the device fetched them, so the cache TTL survives process restarts.
public struct RateSnapshot: Equatable, Sendable, Codable {
    public let rates: ExchangeRates
    public let fetchedAt: Date

    public init(rates: ExchangeRates, fetchedAt: Date) {
        self.rates = rates
        self.fetchedAt = fetchedAt
    }

    /// A snapshot fetched in the future (a clock change) counts as fresh rather than expired.
    public func isFresh(at date: Date, ttl: TimeInterval) -> Bool {
        date.timeIntervalSince(fetchedAt) < ttl
    }
}
