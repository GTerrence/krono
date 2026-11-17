//
//  WidgetExpenseSummary.swift
//  KronoWidget
//

import Foundation

struct WidgetExpenseSummary: Equatable, Sendable {
    let todaySpend: Decimal
    let transactionCount: Int
    let convertedAmount: Decimal
    let convertedCurrencyCode: String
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
            convertedCurrencyCode: "EUR"
        )
    }
}
