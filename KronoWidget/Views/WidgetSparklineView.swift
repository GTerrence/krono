//
//  WidgetSparklineView.swift
//  KronoWidget
//

import SwiftUI

struct WidgetSparklineView: View {
    var body: some View {
        HStack(alignment: .bottom, spacing: KronoTheme.Spacing.sm) {
            bar(label: "M", height: 8, opacity: 0.4)
            bar(label: "A", height: 13, opacity: 1)
            bar(label: "E", height: 10, opacity: 0.6)
        }
        .frame(height: 28, alignment: .bottom)
        .padding(.horizontal, 6)
        .background(
            Color.elevatedSurface.opacity(0.5),
            in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.sm, style: .continuous)
        )
    }
}

private extension WidgetSparklineView {
    func bar(label: String, height: CGFloat, opacity: Double) -> some View {
        VStack(spacing: 2) {
            RoundedRectangle(cornerRadius: 1, style: .continuous)
                .fill(Color.brandPrimary.opacity(opacity))
                .frame(width: 3, height: height)

            Text(label)
                .kronoTextStyle(.caption2)
                .foregroundStyle(Color.labelSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}
