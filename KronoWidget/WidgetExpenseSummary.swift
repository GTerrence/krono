//
//  WidgetExpenseSummary.swift
//  KronoWidget
//

import CoreDomain
import Foundation

struct WidgetExpenseSummary: Equatable, Sendable {
    let todaySpend: Money
    let transactionCount: Int
    let convertedSpend: Money
    let lastUpdated: Date?

    static func empty(currency: CurrencyCode) -> WidgetExpenseSummary {
        WidgetExpenseSummary(
            todaySpend: try! Money(amount: .zero, currency: .base),
            transactionCount: 0,
            convertedSpend: try! Money(amount: .zero, currency: currency),
            lastUpdated: nil
        )
    }
}

extension KronoWidgetEntry {
    static var preview: KronoWidgetEntry {
        KronoWidgetEntry(date: .now, summary: .preview)
    }
}

extension WidgetExpenseSummary {
    static var preview: WidgetExpenseSummary {
        WidgetExpenseSummary(
            todaySpend: try! Money(amount: 485_000, currency: .base),
            transactionCount: 6,
            convertedSpend: try! Money(amount: Decimal(2860) / 100, currency: .eur),
            lastUpdated: Date.now.addingTimeInterval(-120)
        )
    }
}
