//
//  WidgetDIContainer.swift
//  KronoWidget
//

import CoreCurrencyEngine
import CoreDomain
import CorePersistence
import Foundation
import WidgetKit

final class WidgetDIContainer: Sendable {
    static let shared = WidgetDIContainer()

    let currencyPreferences: WidgetCurrencyPreferences
    let rateStorage: any RateStorage

    private let makeRepository: @Sendable () throws -> any TransactionRepositoryProtocol

    init(
        currencyPreferences: WidgetCurrencyPreferences = WidgetCurrencyPreferences(),
        rateStorage: (any RateStorage)? = nil,
        makeRepository: @escaping @Sendable () throws -> any TransactionRepositoryProtocol = {
            try TransactionRepository(container: PersistenceStore.makeContainer())
        }
    ) {
        self.currencyPreferences = currencyPreferences
        self.rateStorage = rateStorage ?? FileRateStorage(fileURL: Self.defaultRateStorageURL())
        self.makeRepository = makeRepository
    }

    private static func defaultRateStorageURL() -> URL {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: PersistenceStore.appGroupIdentifier)?
            .appending(path: KronoWidgetConstants.exchangeRatesFileName)
            ?? FileManager.default.temporaryDirectory.appending(path: KronoWidgetConstants.exchangeRatesFileName)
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
