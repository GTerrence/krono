import Combine
import CoreDomain
import CorePersistence
import Foundation
import SwiftData
import Testing

struct TransactionRepositoryTests {
    @Test @MainActor
    func publishesOwnSavesDeletesAndExternalContextSaves() async throws {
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
        var received: [[Transaction]] = []
        var cancellables = Set<AnyCancellable>()
        repository.transactionsPublisher
            .sink { received.append($0) }
            .store(in: &cancellables)

        try repository.save(first)
        var edited = first
        edited.merchantName = "Kopi Kenangan"
        edited.money = try Money(amount: Decimal(12), currency: .eur)
        edited.category = .others
        edited.isVerified = true
        try repository.save(edited)
        #expect(received == [[], [first], [edited]])
        #expect(received.last?.first?.createdAt == first.createdAt)

        let other = ModelContext(container)
        other.insert(TransactionEntity(second))
        try other.save()
        try await Task.sleep(for: .milliseconds(100))
        #expect(received.last == [second, edited])

        try repository.delete(id: edited.id)
        try repository.delete(id: UUID())
        #expect(received.last == [second])
    }

    @Test @MainActor
    func mostRecentCategoryReturnsLatestSaveForMatchingMerchant() throws {
        let container = try ModelContainer(
            for: TransactionEntity.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let amount = try #require(Decimal(string: "92200"))
        let repository = TransactionRepository(container: container)
        try repository.save(Transaction(
            merchantName: "Cafe",
            money: Money(amount: amount, currency: .idr),
            category: .foodAndDrink,
            createdAt: Date(timeIntervalSince1970: 0)
        ))
        try repository.save(Transaction(
            merchantName: "Cafe",
            money: Money(amount: amount, currency: .idr),
            category: .shopping,
            createdAt: Date(timeIntervalSince1970: 100)
        ))
        try repository.save(Transaction(
            merchantName: "Grab",
            money: Money(amount: amount, currency: .idr),
            category: .transport,
            createdAt: Date(timeIntervalSince1970: 200)
        ))

        #expect(try repository.mostRecentCategory { $0 == "Cafe" } == .shopping)
        #expect(try repository.mostRecentCategory { $0 == "Grab" } == .transport)
        #expect(try repository.mostRecentCategory { $0 == "Unknown" } == nil)
    }
}
