import CoreDomain
import Foundation
import SwiftData

public protocol TransactionRepositoryProtocol: Sendable {
    func changes() async -> AsyncStream<Void>
    func fetchTransactions(from startDate: Date?, to endDate: Date?) async throws -> [Transaction]
    func save(_ transaction: Transaction) async throws
    func delete(id: UUID) async throws
    func mostRecentCategory(where matches: @Sendable (String) -> Bool) async throws -> ExpenseCategory?
}

public extension TransactionRepositoryProtocol {
    func fetchTransactions(from startDate: Date? = nil, to endDate: Date? = nil) async throws -> [Transaction] {
        try await fetchTransactions(from: startDate, to: endDate)
    }
}

public actor TransactionRepository: ModelActor, TransactionRepositoryProtocol {
    public nonisolated let modelContainer: ModelContainer
    public nonisolated let modelExecutor: any ModelExecutor

    public init(container: ModelContainer) {
        let context = ModelContext(container)
        modelContainer = container
        modelExecutor = DefaultSerialModelExecutor(modelContext: context)
    }

    public func changes() -> AsyncStream<Void> {
        let targetContainerID = ObjectIdentifier(modelContainer)

        return AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            nonisolated(unsafe) let observer = NotificationCenter.default.addObserver(
                forName: ModelContext.didSave,
                object: nil,
                queue: nil
            ) { notification in
                guard let context = notification.object as? ModelContext,
                      ObjectIdentifier(context.container) == targetContainerID
                else {
                    return
                }
                continuation.yield(())
            }

            continuation.onTermination = { _ in
                NotificationCenter.default.removeObserver(observer)
            }
        }
    }

    public func fetchTransactions(from startDate: Date? = nil, to endDate: Date? = nil) throws -> [Transaction] {
        let lowerBound = startDate ?? .distantPast
        let upperBound = endDate ?? .distantFuture
        let descriptor = FetchDescriptor<TransactionEntity>(
            predicate: #Predicate { entity in
                entity.createdAt >= lowerBound && entity.createdAt < upperBound
            },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )

        return try modelContext.fetch(descriptor).compactMap { try? $0.makeTransaction() }
    }

    public func save(_ transaction: Transaction) throws {
        let id = transaction.id
        let descriptor = FetchDescriptor<TransactionEntity>(predicate: #Predicate { $0.id == id })
        if let existing = try modelContext.fetch(descriptor).first {
            existing.update(from: transaction)
        } else {
            modelContext.insert(TransactionEntity(transaction))
        }
        try modelContext.save()
    }

    public func delete(id: UUID) throws {
        let descriptor = FetchDescriptor<TransactionEntity>(predicate: #Predicate { $0.id == id })
        guard let existing = try modelContext.fetch(descriptor).first else { return }
        modelContext.delete(existing)
        try modelContext.save()
    }

    public func mostRecentCategory(where matches: @Sendable (String) -> Bool) throws -> ExpenseCategory? {
        let descriptor = FetchDescriptor<TransactionEntity>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        return try modelContext.fetch(descriptor).first(where: { matches($0.merchantName) })?.category
    }
}
