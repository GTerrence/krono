import Combine
import CoreDomain
import CorePersistence
import Foundation
import SwiftData
import Testing

struct TransactionRepositoryTests {
    @Test @MainActor
    func publishesOwnSavesAndExternalContextSaves() async throws {
        let container = try ModelContainer(
            for: TransactionEntity.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let amount = try #require(Decimal(string: "8.50"))
        let first = try Transaction(
            merchantName: "Cafe",
            money: Money(amount: amount, currency: .eur),
            category: .foodAndDrink
        )
        let second = try Transaction(
            merchantName: "Grab",
            money: Money(amount: amount, currency: .eur),
            category: .transport
        )
        let repository = TransactionRepository(container: container)
        var received: [[Transaction]] = []
        var cancellables = Set<AnyCancellable>()
        repository.transactionsPublisher
            .sink { received.append($0) }
            .store(in: &cancellables)

        try repository.save(first)
        var edited = first
        edited.category = .others
        try repository.save(edited)
        #expect(received == [[], [first], [edited]])

        let other = ModelContext(container)
        other.insert(TransactionEntity(second))
        try other.save()
        try await Task.sleep(for: .milliseconds(100))
        #expect(received.last == [second, edited])
    }
}
