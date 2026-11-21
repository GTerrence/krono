//
//  WidgetSpendView.swift
//  KronoWidget
//

import SwiftUI

struct WidgetSpendView: View {
    let summary: WidgetExpenseSummary

    var body: some View {
        VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Today's Spend")
                    .kronoTextStyle(.caption2)
                    .foregroundStyle(Color.labelSecondary)

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("Rp")
                        .kronoTextStyle(.heading3)
                        .foregroundStyle(Color.labelSecondary)

                    Text(
                        summary.todaySpend,
                        format: .number.grouping(.automatic).precision(.fractionLength(0))
                    )
                    .font(.numericHeroMobile)
                    .foregroundStyle(Color.labelPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
            }

            Spacer(minLength: 0)

            transactionBadge
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private extension WidgetSpendView {
    var transactionCountText: String {
        summary.transactionCount == 1
            ? "1 Transaction"
            : "\(summary.transactionCount) Transactions"
    }

    @ViewBuilder
    var updatedLabel: some View {
        if let lastUpdated = summary.lastUpdated, summary.transactionCount > 0 {
            Text("Updated \(Text(lastUpdated, style: .relative)) ago")
        } else {
            Text("No spend today")
        }
    }

    var transactionBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "banknote.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.brandPrimary)
                .frame(width: 22, height: 22)
                .background(
                    Color.brandPrimary.opacity(0.15),
                    in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.sm, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 1) {
                Text(transactionCountText)
                    .kronoTextStyle(.caption2)
                    .foregroundStyle(Color.labelPrimary)

                updatedLabel
                    .kronoTextStyle(.caption2)
                    .foregroundStyle(Color.labelSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background(
            Color.elevatedSurface.opacity(0.6),
            in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.md, style: .continuous)
        )
    }
}
