//
//  WidgetTimelineReloading.swift
//  Krono
//

import WidgetKit

protocol WidgetTimelineReloading: Sendable {
    func reloadExpenseWidget()
}

struct SystemWidgetTimelineReloader: WidgetTimelineReloading {
    func reloadExpenseWidget() {
        WidgetCenter.shared.reloadTimelines(ofKind: KronoWidgetConstants.widgetKind)
    }
}
