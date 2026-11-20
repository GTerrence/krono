import CoreDomain
import CorePersistence
import Foundation
import SwiftData
import Testing

struct TransactionRepositoryTests {
    @Test
    func streamsOwnSavesDeletesExternalContextSavesAndDateRangeFetches() async throws {
        let container = try ModelContainer(
            for: TransactionEntity.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let amount = try #require(Decimal(string: "8.50"))
        let first = try Transaction(
            merchantName: "Cafe",
            money: Money(amount: amount, currency: .eur),
            category: .foodAndDrink,
            createdAt: Date(timeIntervalSince1970: 100)
        )
        let second = try Transaction(
            merchantName: "Grab",
            money: Money(amount: amount, currency: .eur),
            category: .transport,
            createdAt: Date(timeIntervalSince1970: 200)
        )
        let repository = TransactionRepository(container: container)
        var iterator = await repository.transactions().makeAsyncIterator()
        #expect(await iterator.next() == [])

        try await repository.save(first)
        #expect(await iterator.next() == [first])

        // Re-saving an identical transaction is deduplicated and a new subscriber immediately sees latest snapshot.
        try await repository.save(first)
        var secondIterator = await repository.transactions().makeAsyncIterator()
        #expect(await secondIterator.next() == [first])

        var edited = first
        edited.merchantName = "Kopi Kenangan"
        edited.money = try Money(amount: Decimal(12), currency: .eur)
        edited.category = .others
        edited.isVerified = true
        try await repository.save(edited)
        let afterEdit = try #require(await iterator.next())
        #expect(afterEdit == [edited])
        #expect(afterEdit.first?.createdAt == first.createdAt)
        #expect(await secondIterator.next() == [edited])

        let other = ModelContext(container)
        other.insert(TransactionEntity(second))
        try other.save()
        #expect(await iterator.next() == [second, edited])

        #expect(try await repository.fetchTransactions() == [second, edited])
        #expect(try await repository.fetchTransactions(
            from: Date(timeIntervalSince1970: 150),
            to: Date(timeIntervalSince1970: 250)
        ) == [second])

        try await repository.delete(id: edited.id)
        try await repository.delete(id: UUID())
        #expect(await iterator.next() == [second])
    }

    @Test
    func mostRecentCategoryReturnsLatestSaveForMatchingMerchant() async throws {
        let container = try ModelContainer(
            for: TransactionEntity.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let amount = try #require(Decimal(string: "92200"))
        let repository = TransactionRepository(container: container)
        try await repository.save(Transaction(
            merchantName: "Cafe",
            money: Money(amount: amount, currency: .idr),
            category: .foodAndDrink,
            createdAt: Date(timeIntervalSince1970: 0)
        ))
        try await repository.save(Transaction(
            merchantName: "Cafe",
            money: Money(amount: amount, currency: .idr),
            category: .shopping,
            createdAt: Date(timeIntervalSince1970: 100)
        ))
        try await repository.save(Transaction(
            merchantName: "Grab",
            money: Money(amount: amount, currency: .idr),
            category: .transport,
            createdAt: Date(timeIntervalSince1970: 200)
        ))

        #expect(try await repository.mostRecentCategory { $0 == "Cafe" } == .shopping)
        #expect(try await repository.mostRecentCategory { $0 == "Grab" } == .transport)
        #expect(try await repository.mostRecentCategory { $0 == "Unknown" } == nil)
    }
}
