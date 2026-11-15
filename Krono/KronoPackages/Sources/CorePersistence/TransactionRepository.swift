import Combine
import CoreDomain
import Foundation
import SwiftData

@MainActor
public final class TransactionRepository {
    private let context: ModelContext
    private let subject = CurrentValueSubject<[Transaction], Never>([])
    private var saveObserver: AnyCancellable?

    public var transactionsPublisher: AnyPublisher<[Transaction], Never> {
        subject.eraseToAnyPublisher()
    }

    public init(container: ModelContainer) {
        context = ModelContext(container)
        saveObserver = NotificationCenter.default.publisher(for: ModelContext.didSave)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        refresh()
    }

    public func save(_ transaction: Transaction) throws {
        let id = transaction.id
        let descriptor = FetchDescriptor<TransactionEntity>(predicate: #Predicate { $0.id == id })
        if let existing = try context.fetch(descriptor).first {
            existing.update(from: transaction)
        } else {
            context.insert(TransactionEntity(transaction))
        }
        try context.save()
        refresh()
    }

    public func delete(id: UUID) throws {
        let descriptor = FetchDescriptor<TransactionEntity>(predicate: #Predicate { $0.id == id })
        guard let existing = try context.fetch(descriptor).first else { return }
        context.delete(existing)
        try context.save()
        refresh()
    }

    public func mostRecentCategory(where matches: (String) -> Bool) throws -> ExpenseCategory? {
        let descriptor = FetchDescriptor<TransactionEntity>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        return try context.fetch(descriptor).first(where: { matches($0.merchantName) })?.category
    }

    private func refresh() {
        let descriptor = FetchDescriptor<TransactionEntity>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        guard let entities = try? context.fetch(descriptor) else { return }
        let transactions = entities.compactMap { try? $0.makeTransaction() }
        guard transactions != subject.value else { return }
        subject.send(transactions)
    }
}
