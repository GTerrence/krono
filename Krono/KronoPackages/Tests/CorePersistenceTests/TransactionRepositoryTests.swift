import CoreDomain
import CorePersistence
import Foundation
import SwiftData
import Testing

struct TransactionRepositoryTests {
    @Test
    func savesEditsDeletesFetchesExternalContextSavesAndStreamsChanges() async throws {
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
        let repository: any TransactionRepositoryProtocol = TransactionRepository(container: container)
        var changes = await repository.changes().makeAsyncIterator()
        #expect(try await repository.fetchTransactions() == [])

        try await repository.save(first)
        #expect(await changes.next() != nil)
        #expect(try await repository.fetchTransactions() == [first])

        var edited = first
        edited.merchantName = "Kopi Kenangan"
        edited.money = try Money(amount: Decimal(12), currency: .eur)
        edited.category = .others
        edited.isVerified = true
        try await repository.save(edited)
        #expect(await changes.next() != nil)
        let fetchedAfterEdit = try await repository.fetchTransactions()
        #expect(fetchedAfterEdit == [edited])
        #expect(fetchedAfterEdit.first?.createdAt == first.createdAt)

        let other = ModelContext(container)
        other.insert(TransactionEntity(second))
        try other.save()
        #expect(await changes.next() != nil)
        #expect(try await repository.fetchTransactions() == [second, edited])
        #expect(try await repository.fetchTransactions(
            from: Date(timeIntervalSince1970: 150),
            to: Date(timeIntervalSince1970: 250)
        ) == [second])

        try await repository.delete(id: edited.id)
        #expect(await changes.next() != nil)
        try await repository.delete(id: UUID())
        #expect(try await repository.fetchTransactions() == [second])
    }

    @Test
    func mostRecentCategoryReturnsLatestSaveForMatchingMerchant() async throws {
        let container = try ModelContainer(
            for: TransactionEntity.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let amount = try #require(Decimal(string: "92200"))
        let repository: any TransactionRepositoryProtocol = TransactionRepository(container: container)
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
