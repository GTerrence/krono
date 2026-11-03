import CoreDomain
import CorePersistence
import Foundation
import Testing

struct TransactionEntityTests {
    @Test
    func mapsFromTransactionAndBackWithoutLoss() throws {
        let amount = try #require(Decimal(string: "8.50"))
        let original = try Transaction(
            merchantName: "Cafe",
            money: Money(amount: amount, currency: .eur),
            category: .foodAndDrink,
            isVerified: true
        )
        let entity = TransactionEntity(original)
        #expect(entity.amount == amount)
        #expect(try entity.makeTransaction() == original)
    }
}
