//
//  WidgetExpenseSummary.swift
//  KronoWidget
//

import CoreDomain
import Foundation

struct WidgetExpenseSummary: Equatable, Sendable {
    let todaySpend: Decimal
    let transactionCount: Int
    let convertedAmount: Decimal
    let convertedCurrencyCode: String
    let lastUpdated: Date?

    static func empty(currency: CurrencyCode) -> WidgetExpenseSummary {
        WidgetExpenseSummary(
            todaySpend: .zero,
            transactionCount: 0,
            convertedAmount: .zero,
            convertedCurrencyCode: currency.rawValue,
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
            todaySpend: 485_000,
            transactionCount: 6,
            convertedAmount: Decimal(2860) / 100,
            convertedCurrencyCode: CurrencyCode.eur.rawValue,
            lastUpdated: Date.now.addingTimeInterval(-120)
        )
    }
}
