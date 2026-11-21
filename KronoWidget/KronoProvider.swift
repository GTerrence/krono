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

    func getSnapshot(in context: Context, completion: @escaping (KronoWidgetEntry) -> Void) {
        if context.isPreview {
            completion(.preview)
            return
        }
        nonisolated(unsafe) let completion = completion
        Task {
            let entry = await WidgetDIContainer.shared.makeCurrentEntry()
            completion(entry)
        }
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<KronoWidgetEntry>) -> Void) {
        nonisolated(unsafe) let completion = completion
        Task {
            let timeline = await WidgetDIContainer.shared.makeTimeline()
            completion(timeline)
        }
    }
}
