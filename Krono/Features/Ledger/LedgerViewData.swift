//
//  LedgerViewData.swift
//  Krono
//

import Foundation

struct LedgerViewData: Equatable, Sendable, RedactedPlaceholderProviding, EmptyCheckable {
    static var placeholder: LedgerViewData {
        LedgerViewData(
            periodTitle: LedgerMockData.periodTitle,
            summary: LedgerMockData.summary,
            sections: LedgerMockData.sections,
            marketRateText: LedgerMockData.marketRateText
        )
    }

    let periodTitle: String
    let summary: SpendingSummary
    let sections: [LedgerDaySection]
    let marketRateText: String?

    var isEmpty: Bool {
        sections.isEmpty
    }
}
