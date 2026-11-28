//
//  LedgerMockData.swift
//  Krono
//

#if DEBUG
    import CoreDomain
    import Foundation

    enum LedgerMockData {
        static let marketRateText = "1 EUR = Rp 17,450"

        static let sections = makeSections()

        private static func makeSections() -> [LedgerDaySection] {
            let kopi = transaction(
                merchantName: "Kopi Kenangan",
                amount: 42000,
                category: .foodAndDrink,
                dayOffset: 0,
                hour: 14,
                minute: 20
            )
            let grandLucky = transaction(
                merchantName: "Grand Lucky Supermarket",
                amount: 312_500,
                category: .shopping,
                dayOffset: 0,
                hour: 11,
                minute: 45
            )
            let shell = transaction(
                merchantName: "Shell V-Power",
                amount: 130_500,
                category: .transport,
                dayOffset: 0,
                hour: 9,
                minute: 15
            )
            let cinema = transaction(
                merchantName: "Cinema XXI",
                amount: 150_000,
                category: .others,
                dayOffset: 1,
                hour: 19,
                minute: 40
            )
            let uniqlo = transaction(
                merchantName: "Uniqlo Grand Indonesia",
                amount: 400_000,
                category: .shopping,
                dayOffset: 1,
                hour: 16,
                minute: 5
            )

            return [
                LedgerDaySection(
                    id: "today",
                    title: "Today, 14 June",
                    total: money(485_000, .idr),
                    items: [kopi, grandLucky, shell],
                    conversions: [
                        kopi.id: [money(2.41, .eur), money(392, .jpy), money(3.64, .sgd), money(27.38, .sek)],
                        grandLucky.id: [money(17.90, .eur), money(3016, .jpy), money(27.09, .sgd), money(203.75, .sek)],
                        shell.id: [money(7.50, .eur), money(1259, .jpy), money(11.31, .sgd), money(85.09, .sek)],
                    ]
                ),
                LedgerDaySection(
                    id: "yesterday",
                    title: "Yesterday, 13 June",
                    total: money(550_000, .idr),
                    items: [cinema, uniqlo],
                    conversions: [
                        cinema.id: [money(8.60, .eur)],
                        uniqlo.id: [money(22.90, .eur)],
                    ]
                ),
            ]
        }

        private static func transaction(
            merchantName: String,
            amount: Decimal,
            category: ExpenseCategory,
            dayOffset: Int,
            hour: Int,
            minute: Int
        ) -> Transaction {
            Transaction(
                merchantName: merchantName,
                money: money(amount, .idr),
                category: category,
                createdAt: date(dayOffset: dayOffset, hour: hour, minute: minute)
            )
        }

        private static func date(dayOffset: Int, hour: Int, minute: Int) -> Date {
            let calendar = Calendar.current
            let day = calendar.date(byAdding: .day, value: -dayOffset, to: Date()) ?? Date()
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }

        private static func money(_ amount: Decimal, _ currency: CurrencyCode) -> Money {
            try! Money(amount: amount, currency: currency)
        }
    }
#endif
