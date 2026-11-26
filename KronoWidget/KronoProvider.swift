//
//  KronoProvider.swift
//  Krono
//
//  Created by Terrence Pramono on 11/17/26.
//

import CoreDomain
import Foundation
import WidgetKit

struct KronoWidgetEntry: TimelineEntry {
    let date: Date
    let summary: WidgetExpenseSummary
}

struct KronoProvider: TimelineProvider {
    private let currencyPreferences: WidgetCurrencyPreferences
    private let currencyConverter: any CurrencyConverting
    private let makeRepository: @Sendable () throws -> any TransactionRepositoryProtocol

    init(
        currencyPreferences: WidgetCurrencyPreferences,
        currencyConverter: any CurrencyConverting,
        makeRepository: @escaping @Sendable () throws -> any TransactionRepositoryProtocol
    ) {
        self.currencyPreferences = currencyPreferences
        self.currencyConverter = currencyConverter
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
        let (targetCurrency, transactions) = await loadInputs(now: now, calendar: calendar)
        let summary = await WidgetSnapshotBuilder.buildSummary(
            from: transactions,
            targetCurrency: targetCurrency,
            currencyConverter: currencyConverter,
            now: now,
            calendar: calendar
        )
        return KronoWidgetEntry(date: now, summary: summary)
    }

    func makeTimeline(now: Date = Date(), calendar: Calendar = .current) async -> Timeline<KronoWidgetEntry> {
        let (targetCurrency, transactions) = await loadInputs(now: now, calendar: calendar)
        return await WidgetSnapshotBuilder.buildTimeline(
            from: transactions,
            targetCurrency: targetCurrency,
            currencyConverter: currencyConverter,
            now: now,
            calendar: calendar
        )
    }

    private func loadInputs(now: Date, calendar: Calendar) async -> (CurrencyCode, [CoreDomain.Transaction]) {
        let targetCurrency = currencyPreferences.selectedCurrency
        let transactions = await (try? fetchTodayTransactions(now: now, calendar: calendar)) ?? []
        return (targetCurrency, transactions)
    }

    private func fetchTodayTransactions(now: Date, calendar: Calendar) async throws -> [CoreDomain.Transaction] {
        let repository = try makeRepository()
        let day = calendar.dayInterval(for: now)
        return try await repository.fetchTransactions(from: day.start, to: day.end)
    }
}
