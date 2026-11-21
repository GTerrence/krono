//
//  KronoProvider.swift
//  Krono
//
//  Created by Terrence Pramono on 11/17/26.
//

import CoreCurrencyEngine
import CoreDomain
import CorePersistence
import Foundation
import WidgetKit

struct KronoWidgetEntry: TimelineEntry {
    let date: Date
    let summary: WidgetExpenseSummary
}

struct KronoProvider: TimelineProvider {
    private let currencyPreferences: WidgetCurrencyPreferences
    private let rateStorage: any RateStorage
    private let makeRepository: @Sendable () throws -> any TransactionRepositoryProtocol

    init(
        currencyPreferences: WidgetCurrencyPreferences,
        rateStorage: any RateStorage,
        makeRepository: @escaping @Sendable () throws -> any TransactionRepositoryProtocol
    ) {
        self.currencyPreferences = currencyPreferences
        self.rateStorage = rateStorage
        self.makeRepository = makeRepository
    }

    func placeholder(in _: Context) -> KronoWidgetEntry {
        .preview
    }

    func getSnapshot(in context: Context, completion: @escaping (KronoWidgetEntry) -> Void) {
        if context.isPreview {
            completion(.preview)
            return
        }
        nonisolated(unsafe) let completion = completion
        Task {
            let entry = await makeCurrentEntry()
            completion(entry)
        }
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<KronoWidgetEntry>) -> Void) {
        nonisolated(unsafe) let completion = completion
        Task {
            let timeline = await makeTimeline()
            completion(timeline)
        }
    }

    func makeCurrentEntry(now: Date = Date(), calendar: Calendar = .current) async -> KronoWidgetEntry {
        let targetCurrency = currencyPreferences.selectedCurrency
        let rates = rateStorage.load()?.rates ?? .bundledSeed
        let transactions = await (try? fetchTodayTransactions(now: now, calendar: calendar)) ?? []
        let summary = WidgetSnapshotBuilder.buildSummary(
            from: transactions,
            targetCurrency: targetCurrency,
            rates: rates,
            now: now,
            calendar: calendar
        )
        return KronoWidgetEntry(date: now, summary: summary)
    }

    func makeTimeline(now: Date = Date(), calendar: Calendar = .current) async -> Timeline<KronoWidgetEntry> {
        let targetCurrency = currencyPreferences.selectedCurrency
        let rates = rateStorage.load()?.rates ?? .bundledSeed
        let transactions = await (try? fetchTodayTransactions(now: now, calendar: calendar)) ?? []
        return WidgetSnapshotBuilder.buildTimeline(
            from: transactions,
            targetCurrency: targetCurrency,
            rates: rates,
            now: now,
            calendar: calendar
        )
    }

    private func fetchTodayTransactions(now: Date, calendar: Calendar) async throws -> [CoreDomain.Transaction] {
        let repository = try makeRepository()
        let todayStart = calendar.startOfDay(for: now)
        let nextDayStart = calendar.date(byAdding: .day, value: 1, to: todayStart)
            ?? now.addingTimeInterval(24 * 60 * 60)

        return try await repository.fetchTransactions(from: todayStart, to: nextDayStart)
    }
}
