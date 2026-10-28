import Foundation

public enum MoneyError: Error, Equatable, Sendable {
    case negativeAmount
}

public struct Money: Hashable, Codable, Sendable {
    private enum CodingKeys: String, CodingKey {
        case amount
        case currency
    }

    public let amount: Decimal
    public let currency: CurrencyCode

    public init(amount: Decimal, currency: CurrencyCode) throws {
        guard amount >= 0 else { throw MoneyError.negativeAmount }
        var source = amount
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, currency.minorUnitDigits, .bankers)
        self.amount = rounded
        self.currency = currency
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(
            amount: container.decode(Decimal.self, forKey: .amount),
            currency: container.decode(CurrencyCode.self, forKey: .currency)
        )
    }
}
