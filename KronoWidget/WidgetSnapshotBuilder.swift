//
//  WidgetSnapshotBuilder.swift
//  KronoWidget
//

import CoreDomain
import Foundation
import WidgetKit

enum WidgetSnapshotBuilder {
    static func buildSummary(
        from transactions: [CoreDomain.Transaction],
        targetCurrency: CurrencyCode,
        currencyConverter: any CurrencyConverting,
        now: Date = Date(),
        calendar: Calendar = .current
    ) async -> WidgetExpenseSummary {
        let todayTransactions = transactions.filter { calendar.isDate($0.createdAt, inSameDayAs: now) }
        let todaySpendAmount = todayTransactions
            .filter { $0.money.currency == .base }
            .reduce(Decimal.zero) { $0 + $1.money.amount }

        let todaySpend = (try? Money(amount: todaySpendAmount, currency: .base))
            ?? (try! Money(amount: .zero, currency: .base))
        let convertedSpend = await (try? currencyConverter.convert(todaySpend, to: targetCurrency).money)
            ?? (try! Money(amount: .zero, currency: targetCurrency))

        return WidgetExpenseSummary(
            todaySpend: todaySpend,
            transactionCount: todayTransactions.count,
            convertedSpend: convertedSpend,
            lastUpdated: todayTransactions.isEmpty ? nil : now
        )
    }

    static func buildTimeline(
        from transactions: [CoreDomain.Transaction],
        targetCurrency: CurrencyCode,
        currencyConverter: any CurrencyConverting,
        now: Date = Date(),
        calendar: Calendar = .current
    ) async -> Timeline<KronoWidgetEntry> {
        let nextDayStart = calendar.dayInterval(for: now).end
        let currentSummary = await buildSummary(
            from: transactions,
            targetCurrency: targetCurrency,
            currencyConverter: currencyConverter,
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
