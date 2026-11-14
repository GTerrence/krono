//
//  LedgerSnapshotBuilder.swift
//  Krono
//

import CoreCurrencyEngine
import CoreDomain
import Foundation

enum LedgerSnapshotBuilder {
    private static let summaryCurrencies: [CurrencyCode] = [.idr, .eur, .jpy]
    private static let rowConversionCurrencies: [CurrencyCode] = [.eur, .jpy]

    static func build(
        transactions: [CoreDomain.Transaction],
        selectedMonth: Date,
        selectedCurrency: CurrencyCode,
        currencyStore: CurrencyStore,
        now: Date = Date(),
        calendar: Calendar = .current
    ) async -> LedgerViewData {
        let periodTitle = selectedMonth.formatted(.dateTime.month(.wide).year())
        let monthTransactions = transactions
            .filter { calendar.isDate($0.createdAt, equalTo: selectedMonth, toGranularity: .month) }
            .sorted { $0.createdAt > $1.createdAt }

        let sections = await buildSections(
            from: monthTransactions,
            currencyStore: currencyStore,
            now: now,
            calendar: calendar
        )

        let summary = await buildSummary(
            from: transactions,
            selectedCurrency: selectedCurrency,
            currencyStore: currencyStore,
            now: now,
            calendar: calendar
        )

        let rateCurrency: CurrencyCode = selectedCurrency == .idr ? .eur : selectedCurrency
        let marketRateText = await buildMarketRateText(for: rateCurrency, currencyStore: currencyStore)

        return LedgerViewData(
            periodTitle: periodTitle,
            summary: summary,
            sections: sections,
            marketRateText: marketRateText
        )
    }

    private static func buildSections(
        from transactions: [CoreDomain.Transaction],
        currencyStore: CurrencyStore,
        now: Date,
        calendar: Calendar
    ) async -> [LedgerDaySection] {
        let grouped = Dictionary(grouping: transactions) { transaction in
            calendar.startOfDay(for: transaction.createdAt)
        }

        let sortedDays = grouped.keys.sorted(by: >)
        var sections: [LedgerDaySection] = []
        sections.reserveCapacity(sortedDays.count)

        for day in sortedDays {
            let dayItems = (grouped[day] ?? []).sorted { $0.createdAt > $1.createdAt }
            let dayTotalAmount = dayItems.reduce(Decimal.zero) { $0 + $1.money.amount }
            let dayTotal = (try? Money(amount: dayTotalAmount, currency: .idr)) ?? zeroMoney(in: .idr)

            var conversions: [CoreDomain.Transaction.ID: [Money]] = [:]
            conversions.reserveCapacity(dayItems.count)
            for item in dayItems {
                var itemConversions: [Money] = []
                for target in rowConversionCurrencies where target != item.money.currency {
                    if let converted = await convert(item.money, to: target, using: currencyStore) {
                        itemConversions.append(converted)
                    }
                }
                conversions[item.id] = itemConversions
            }

            sections.append(
                LedgerDaySection(
                    id: day.formatted(.iso8601.year().month().day()),
                    title: sectionTitle(for: day, now: now, calendar: calendar),
                    total: dayTotal,
                    items: dayItems,
                    conversions: conversions
                )
            )
        }

        return sections
    }

    private static func buildSummary(
        from transactions: [CoreDomain.Transaction],
        selectedCurrency: CurrencyCode,
        currencyStore: CurrencyStore,
        now: Date,
        calendar: Calendar
    ) async -> SpendingSummary {
        let todayStart = calendar.startOfDay(for: now)
        let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart

        let todayIDR = totalAmount(on: todayStart, in: transactions, calendar: calendar)
        let yesterdayIDR = totalAmount(on: yesterdayStart, in: transactions, calendar: calendar)

        let todayMoneyIDR = (try? Money(amount: todayIDR, currency: .idr)) ?? zeroMoney(in: .idr)
        let todaySpend = await convert(todayMoneyIDR, to: selectedCurrency, using: currencyStore)
            ?? zeroMoney(in: selectedCurrency)

        var currencyOptions: [CurrencyOption] = []
        currencyOptions.reserveCapacity(summaryCurrencies.count)
        for code in summaryCurrencies {
            if code == .idr {
                currencyOptions.append(CurrencyOption(code: .idr, title: CurrencyCode.idr.rawValue))
            } else {
                let converted = await convert(todayMoneyIDR, to: code, using: currencyStore) ?? zeroMoney(in: code)
                currencyOptions.append(CurrencyOption(code: code, title: converted.formattedDisplay))
            }
        }

        let mondayOffset = (calendar.component(.weekday, from: todayStart) + 5) % 7
        let weekStart = calendar.date(byAdding: .day, value: -mondayOffset, to: todayStart) ?? todayStart

        var weeklyVelocity: [DailySpend] = []
        weeklyVelocity.reserveCapacity(7)
        var weekToDateIDR = Decimal.zero

        for dayIndex in 0 ..< 7 {
            let day = calendar.date(byAdding: .day, value: dayIndex, to: weekStart) ?? weekStart
            let dayIDR = totalAmount(on: day, in: transactions, calendar: calendar)
            if dayIndex <= mondayOffset {
                weekToDateIDR += dayIDR
            }

            let dayMoneyIDR = (try? Money(amount: dayIDR, currency: .idr)) ?? zeroMoney(in: .idr)
            let convertedDay = await convert(dayMoneyIDR, to: selectedCurrency, using: currencyStore)
                ?? zeroMoney(in: selectedCurrency)

            weeklyVelocity.append(
                DailySpend(
                    id: dayIndex,
                    weekday: day.formatted(.dateTime.weekday(.narrow)),
                    amount: convertedDay.amount,
                    isToday: calendar.isDate(day, inSameDayAs: todayStart)
                )
            )
        }

        let elapsedDays = Decimal(mondayOffset + 1)
        let averageIDR = weekToDateIDR / elapsedDays
        let averageMoneyIDR = (try? Money(amount: averageIDR, currency: .idr)) ?? zeroMoney(in: .idr)
        let dailyAverage = await convert(averageMoneyIDR, to: selectedCurrency, using: currencyStore)
            ?? zeroMoney(in: selectedCurrency)

        let vsYesterdayPercent = percentChange(from: yesterdayIDR, to: todayIDR)

        return SpendingSummary(
            todaySpend: todaySpend,
            currencyOptions: currencyOptions,
            weeklyVelocity: weeklyVelocity,
            dailyAverage: dailyAverage,
            vsYesterdayPercent: vsYesterdayPercent
        )
    }

    private static func buildMarketRateText(
        for currency: CurrencyCode,
        currencyStore: CurrencyStore
    ) async -> String? {
        guard currency != .idr,
              let sampleIDR = try? Money(amount: Decimal(1_000_000), currency: .idr),
              let conversion = try? await currencyStore.convert(sampleIDR, to: currency),
              conversion.money.amount > 0
        else {
            return nil
        }

        let idrPerUnit = Decimal(1_000_000) / conversion.money.amount
        guard let roundedIDR = try? Money(amount: idrPerUnit, currency: .idr) else {
            return nil
        }
        return "1 \(currency.rawValue) = \(roundedIDR.formattedDisplay)"
    }

    private static func convert(
        _ money: Money,
        to target: CurrencyCode,
        using currencyStore: CurrencyStore
    ) async -> Money? {
        if money.currency == target {
            return money
        }
        guard money.currency == .idr else {
            return nil
        }
        return try? await currencyStore.convert(money, to: target).money
    }

    private static func totalAmount(
        on day: Date,
        in transactions: [CoreDomain.Transaction],
        calendar: Calendar
    ) -> Decimal {
        transactions
            .filter { calendar.isDate($0.createdAt, inSameDayAs: day) }
            .reduce(Decimal.zero) { $0 + $1.money.amount }
    }

    private static func percentChange(from previous: Decimal, to current: Decimal) -> Int {
        if previous == 0 {
            return current > 0 ? 100 : 0
        }
        var rawPercent = ((current - previous) / previous) * Decimal(100)
        var rounded = Decimal()
        NSDecimalRound(&rounded, &rawPercent, 0, .bankers)
        return NSDecimalNumber(decimal: rounded).intValue
    }

    private static func sectionTitle(for day: Date, now: Date, calendar: Calendar) -> String {
        let dayMonth = day.formatted(.dateTime.day().month(.wide))
        if calendar.isDateInToday(day) {
            return "Today, \(dayMonth)"
        }
        if calendar.isDateInYesterday(day) {
            return "Yesterday, \(dayMonth)"
        }
        if calendar.isDate(day, equalTo: now, toGranularity: .year) {
            return dayMonth
        }
        return day.formatted(.dateTime.day().month(.wide).year())
    }

    private static func zeroMoney(in currency: CurrencyCode) -> Money {
        try! Money(amount: 0, currency: currency)
    }
}
