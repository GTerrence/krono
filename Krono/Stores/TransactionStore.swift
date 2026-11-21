//
//  TransactionStore.swift
//  Krono
//

import CoreDomain
import CorePersistence
import Foundation
import Observation

@Observable
@MainActor
final class TransactionStore {
    private(set) var transactions: [CoreDomain.Transaction] = []

    let repository: any TransactionRepositoryProtocol

    @ObservationIgnored private let widgetReloader: any WidgetTimelineReloading
    @ObservationIgnored private var hasLoaded = false
    @ObservationIgnored private var loadTask: Task<Void, any Error>?
    @ObservationIgnored private var observationTask: Task<Void, Never>?

    init(
        repository: any TransactionRepositoryProtocol,
        widgetReloader: any WidgetTimelineReloading = SystemWidgetTimelineReloader()
    ) {
        self.repository = repository
        self.widgetReloader = widgetReloader
    }

    isolated deinit {
        loadTask?.cancel()
        observationTask?.cancel()
    }

    func load() async throws {
        if hasLoaded {
            return
        }
        if let loadTask {
            try await loadTask.value
            return
        }

        let task = Task {
            let stream = await repository.changes()
            transactions = try await repository.fetchTransactions()
            hasLoaded = true
            widgetReloader.reloadExpenseWidget()
            startObservingChanges(from: stream)
        }
        loadTask = task
        defer { loadTask = nil }
        try await task.value
    }

    private func startObservingChanges(from stream: AsyncStream<Void>) {
        guard observationTask == nil else { return }
        observationTask = Task { [weak self, repository] in
            for await _ in stream {
                guard let self, !Task.isCancelled else { break }
                await refresh(using: repository)
            }
        }
    }

    private func refresh(using repository: any TransactionRepositoryProtocol) async {
        guard hasLoaded else { return }
        do {
            let fetched = try await repository.fetchTransactions()
            guard !Task.isCancelled else { return }
            if fetched != transactions {
                transactions = fetched
                widgetReloader.reloadExpenseWidget()
            }
        } catch {
            // Keep the latest valid snapshot if a background refresh fetch fails.
        }
    }
}
