import Foundation

public struct Transaction: Identifiable, Hashable, Codable, Sendable {
    public let id: UUID
    public var merchantName: String
    public var money: Money
    public var category: ExpenseCategory
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        merchantName: String,
        money: Money,
        category: ExpenseCategory,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.merchantName = merchantName
        self.money = money
        self.category = category
        self.createdAt = createdAt
    }
}
