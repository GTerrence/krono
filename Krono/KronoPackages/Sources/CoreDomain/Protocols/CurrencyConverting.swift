public struct CurrencyConversion: Equatable, Sendable {
    public let money: Money
    public let publishedOn: String

    public init(money: Money, publishedOn: String) {
        self.money = money
        self.publishedOn = publishedOn
    }
}

public protocol CurrencyConverting: Sendable {
    func convert(_ money: Money, to target: CurrencyCode) async throws -> CurrencyConversion
}
