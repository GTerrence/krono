//
//  CycleWidgetCurrencyIntent.swift
//  KronoWidget
//

import AppIntents

struct CycleWidgetCurrencyIntent: AppIntent {
    static let title: LocalizedStringResource = "Cycle Widget Currency"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        WidgetDIContainer.shared.currencyPreferences.cycleNext()
        return .result()
    }
}
