//
//  WidgetSnapshotBuilder.swift
//  KronoWidget
//

import CoreCurrencyEngine
import CoreDomain
import Foundation
import WidgetKit

enum WidgetSnapshotBuilder {
    static func buildSummary(
        from transactions: [CoreDomain.Transaction],
        targetCurrency: CurrencyCode,
        rates: ExchangeRates,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> WidgetExpenseSummary {
        let todayTransactions = transactions.filter { calendar.isDate($0.createdAt, inSameDayAs: now) }
        let todaySpendIDR = todayTransactions
            .filter { $0.money.currency == .idr }
            .reduce(Decimal.zero) { $0 + $1.money.amount }

        let rate = rates.rate(for: targetCurrency)
            ?? ExchangeRates.bundledSeed.rate(for: targetCurrency)
            ?? .zero
        let convertedAmount = (try? Money(amount: todaySpendIDR * rate, currency: targetCurrency))?.amount ?? .zero

        return WidgetExpenseSummary(
            todaySpend: todaySpendIDR,
            transactionCount: todayTransactions.count,
            convertedAmount: convertedAmount,
            convertedCurrencyCode: targetCurrency.rawValue,
            lastUpdated: todayTransactions.isEmpty ? nil : now
        )
    }

    static func buildTimeline(
        from transactions: [CoreDomain.Transaction],
        targetCurrency: CurrencyCode,
        rates: ExchangeRates,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> Timeline<KronoWidgetEntry> {
        let todayStart = calendar.startOfDay(for: now)
        let nextDayStart = calendar.date(byAdding: .day, value: 1, to: todayStart)
            ?? now.addingTimeInterval(24 * 60 * 60)

        let currentSummary = buildSummary(
            from: transactions,
            targetCurrency: targetCurrency,
            rates: rates,
            now: now,
            calendar: calendar
        )
        let currentEntry = KronoWidgetEntry(date: now, summary: currentSummary)
        let midnightEntry = KronoWidgetEntry(
            date: nextDayStart,
            summary: .empty(currency: targetCurrency)
        )

        return Timeline(entries: [currentEntry, midnightEntry], policy: .after(nextDayStart))
    }
}
