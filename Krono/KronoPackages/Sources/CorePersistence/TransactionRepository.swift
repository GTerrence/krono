import CoreDomain
import Foundation
import SwiftData

public protocol TransactionRepositoryProtocol: Sendable {
    func transactions() async -> AsyncStream<[Transaction]>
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

    private var continuations: [UUID: AsyncStream<[Transaction]>.Continuation] = [:]
    private var latestTransactions: [Transaction] = []
    private var hasLoadedSnapshot = false
    private var saveObserver: (any NSObjectProtocol)?

    public init(container: ModelContainer) {
        let context = ModelContext(container)
        modelContainer = container
        modelExecutor = DefaultSerialModelExecutor(modelContext: context)
    }

    isolated deinit {
        if let saveObserver {
            NotificationCenter.default.removeObserver(saveObserver)
        }
        for continuation in continuations.values {
            continuation.finish()
        }
    }

    public func transactions() -> AsyncStream<[Transaction]> {
        if !hasLoadedSnapshot {
            reloadFromStore()
        }
        startObservingIfNeeded()

        let id = UUID()
        let (stream, continuation) = AsyncStream<[Transaction]>.makeStream()
        continuation.yield(latestTransactions)
        continuations[id] = continuation
        continuation.onTermination = { [weak self] _ in
            Task { await self?.removeContinuation(id: id) }
        }
        return stream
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

    private func startObservingIfNeeded() {
        guard saveObserver == nil else { return }
        saveObserver = NotificationCenter.default.addObserver(
            forName: ModelContext.didSave,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            Task { await self?.reloadFromStoreIfObserving() }
        }
    }

    private func removeContinuation(id: UUID) {
        continuations[id] = nil
        guard continuations.isEmpty else { return }
        if let saveObserver {
            NotificationCenter.default.removeObserver(saveObserver)
            self.saveObserver = nil
        }
        hasLoadedSnapshot = false
        latestTransactions = []
    }

    private func reloadFromStoreIfObserving() {
        guard !continuations.isEmpty else {
            hasLoadedSnapshot = false
            latestTransactions = []
            return
        }
        reloadFromStore()
    }

    private func reloadFromStore() {
        let descriptor = FetchDescriptor<TransactionEntity>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        guard let entities = try? modelContext.fetch(descriptor) else { return }
        publish(entities.compactMap { try? $0.makeTransaction() })
    }

    private func publish(_ transactions: [Transaction]) {
        let didChange = !hasLoadedSnapshot || transactions != latestTransactions
        hasLoadedSnapshot = true
        guard didChange else { return }
        latestTransactions = transactions
        for continuation in continuations.values {
            continuation.yield(transactions)
        }
    }
}
