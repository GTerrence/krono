//
//  LedgerMockData.swift
//  Krono
//

import CoreDomain
import Foundation

enum LedgerMockData {
    static let periodTitle = "June 2025"

    static let summary = SpendingSummary(
        todaySpend: money(485_000, .idr),
        currencyOptions: [
            CurrencyOption(code: .idr, title: "IDR"),
            CurrencyOption(code: .eur, title: "€27.80"),
            CurrencyOption(code: .jpy, title: "¥4,520"),
        ],
        weeklyVelocity: [
            DailySpend(id: 0, weekday: "M", amount: 380_000, isToday: false),
            DailySpend(id: 1, weekday: "T", amount: 510_000, isToday: false),
            DailySpend(id: 2, weekday: "W", amount: 290_000, isToday: false),
            DailySpend(id: 3, weekday: "T", amount: 620_000, isToday: false),
            DailySpend(id: 4, weekday: "F", amount: 450_000, isToday: false),
            DailySpend(id: 5, weekday: "S", amount: 485_000, isToday: true),
            DailySpend(id: 6, weekday: "S", amount: 0, isToday: false),
        ],
        dailyAverage: money(420_000, .idr),
        vsYesterdayPercent: -12
    )

    static let sections = [
        LedgerDaySection(
            id: "today",
            title: "Today, 14 June",
            total: money(485_000, .idr),
            items: [
                ExpenseRowItem(
                    id: UUID(),
                    merchantName: "Kopi Kenangan",
                    time: "14:20",
                    category: .foodAndDrink,
                    money: money(42000, .idr),
                    convertedMoney: money(2.40, .eur)
                ),
                ExpenseRowItem(
                    id: UUID(),
                    merchantName: "Grand Lucky Supermarket",
                    time: "11:45",
                    category: .shopping,
                    money: money(312_500, .idr),
                    convertedMoney: money(17.90, .eur)
                ),
                ExpenseRowItem(
                    id: UUID(),
                    merchantName: "Shell V-Power",
                    time: "09:15",
                    category: .transport,
                    money: money(130_500, .idr),
                    convertedMoney: money(7.50, .eur)
                ),
            ]
        ),
        LedgerDaySection(
            id: "yesterday",
            title: "Yesterday, 13 June",
            total: money(550_000, .idr),
            items: [
                ExpenseRowItem(
                    id: UUID(),
                    merchantName: "Cinema XXI",
                    time: "19:40",
                    category: .others,
                    money: money(150_000, .idr),
                    convertedMoney: money(8.60, .eur)
                ),
                ExpenseRowItem(
                    id: UUID(),
                    merchantName: "Uniqlo Grand Indonesia",
                    time: "16:05",
                    category: .shopping,
                    money: money(400_000, .idr),
                    convertedMoney: money(22.90, .eur)
                ),
            ]
        ),
    ]

    private static func money(_ amount: Decimal, _ currency: CurrencyCode) -> Money {
        try! Money(amount: amount, currency: currency)
    }
}
