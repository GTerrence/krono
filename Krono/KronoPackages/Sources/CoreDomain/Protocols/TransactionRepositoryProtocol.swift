import Foundation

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
