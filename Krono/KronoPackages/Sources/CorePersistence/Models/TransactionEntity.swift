import CoreDomain
import Foundation
import SwiftData

@Model
public final class TransactionEntity {
    @Attribute(.unique) public var id: UUID
    public var merchantName: String
    public var amount: Decimal
    public var currency: CurrencyCode
    public var category: ExpenseCategory
    public var createdAt: Date
    public var isVerified: Bool

    public init(_ transaction: Transaction) {
        id = transaction.id
        merchantName = transaction.merchantName
        amount = transaction.money.amount
        currency = transaction.money.currency
        category = transaction.category
        createdAt = transaction.createdAt
        isVerified = transaction.isVerified
    }

    public func update(from transaction: Transaction) {
        merchantName = transaction.merchantName
        amount = transaction.money.amount
        currency = transaction.money.currency
        category = transaction.category
        createdAt = transaction.createdAt
        isVerified = transaction.isVerified
    }

    public func makeTransaction() throws -> Transaction {
        try Transaction(
            id: id,
            merchantName: merchantName,
            money: Money(amount: amount, currency: currency),
            category: category,
            createdAt: createdAt,
            isVerified: isVerified
        )
    }
}
