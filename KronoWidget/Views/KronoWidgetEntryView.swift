//
//  KronoWidgetEntryView.swift
//  KronoWidget
//

import SwiftUI

struct KronoWidgetEntryView: View {
    let entry: KronoWidgetEntry

    var body: some View {
        VStack(spacing: KronoTheme.Spacing.xs) {
            header

            Rectangle()
                .fill(Color.hairlineBorder)
                .frame(height: 0.5)

            HStack(alignment: .top, spacing: KronoTheme.Spacing.md) {
                WidgetSpendView(summary: entry.summary)

                Rectangle()
                    .fill(Color.hairlineBorder)
                    .frame(width: 0.5)
                    .frame(maxHeight: .infinity)

                WidgetConversionView(summary: entry.summary)
            }
        }
    }

    private var header: some View {
        HStack(spacing: KronoTheme.Spacing.sm) {
            Image(systemName: "wallet.pass.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(
                    Color.brandPrimary,
                    in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.sm, style: .continuous)
                )

            Text("Expenses")
                .kronoTextStyle(.headline)
                .foregroundStyle(Color.labelPrimary)

            Spacer(minLength: KronoTheme.Spacing.sm)

            todayBadge
        }
    }

    private var todayBadge: some View {
        HStack(spacing: KronoTheme.Spacing.xs) {
            Circle()
                .fill(Color.green)
                .frame(width: 5, height: 5)

            Text("Today")
                .kronoTextStyle(.caption2)
                .foregroundStyle(Color.labelSecondary)
        }
        .padding(.horizontal, KronoTheme.Spacing.sm)
        .padding(.vertical, 2)
        .background(Color.elevatedSurface.opacity(0.6), in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
        }
    }
}
