//
//  KronoWidget.swift
//  KronoWidget
//
//  Created by Terrence Pramono on 11/17/26.
//

import SwiftUI
import WidgetKit

struct KronoWidget: Widget {
    let kind = KronoWidgetConstants.widgetKind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WidgetDIContainer.shared.makeProvider()) { entry in
            KronoWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.cardSurface
                }
        }
        .configurationDisplayName("Expenses")
        .description("Today's spending at a glance.")
        .supportedFamilies([.systemMedium])
    }
}

#Preview(as: .systemMedium) {
    KronoWidget()
} timeline: {
    KronoWidgetEntry.preview
}
