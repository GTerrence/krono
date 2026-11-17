//
//  KronoProvider.swift
//  Krono
//
//  Created by Terrence Pramono on 11/17/26.
//

import WidgetKit

struct KronoWidgetEntry: TimelineEntry {
    let date: Date
    let summary: WidgetExpenseSummary
}

struct KronoProvider: TimelineProvider {
    func placeholder(in _: Context) -> KronoWidgetEntry {
        .preview
    }

    func getSnapshot(in _: Context, completion: @escaping (KronoWidgetEntry) -> Void) {
        completion(.preview)
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<KronoWidgetEntry>) -> Void) {
        completion(Timeline(entries: [.preview], policy: .atEnd))
    }
}
