/// Anything that can quote IDR-based rates, such as `FrankfurterAPIClient` or a test double.
public protocol RateSource: Sendable {
    func fetchRates() async throws -> ExchangeRates
}
