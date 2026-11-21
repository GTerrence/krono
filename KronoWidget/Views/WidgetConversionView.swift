//
//  WidgetConversionView.swift
//  KronoWidget
//

import AppIntents
import SwiftUI

struct WidgetConversionView: View {
    let summary: WidgetExpenseSummary

    var body: some View {
        VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: KronoTheme.Spacing.xs) {
                    Text("CONVERTED")
                        .kronoTextStyle(.caption2)
                        .foregroundStyle(Color.labelSecondary)

                    Spacer(minLength: 0)

                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.green)
                }

                Text(
                    summary.convertedAmount,
                    format: .currency(code: summary.convertedCurrencyCode)
                )
                .font(.system(.title3, design: .rounded).monospacedDigit().weight(.bold))
                .foregroundStyle(Color.brandPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

                Text("\(summary.convertedCurrencyCode) Live Rate")
                    .kronoTextStyle(.caption2)
                    .foregroundStyle(Color.labelSecondary)
            }

            Spacer(minLength: 0)

            Button(intent: CycleWidgetCurrencyIntent()) {
                cycleCurrencyPill
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: 124, maxHeight: .infinity, alignment: .topLeading)
    }
}

private extension WidgetConversionView {
    var cycleCurrencyPill: some View {
        HStack(spacing: KronoTheme.Spacing.xs) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 9, weight: .semibold))

            Text("Cycle Curr")
                .kronoTextStyle(.caption2)
                .fontWeight(.semibold)
        }
        .foregroundStyle(Color.brandPrimary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(Color.brandPrimary.opacity(0.18), in: Capsule())
        .overlay {
            Capsule()
                .strokeBorder(Color.brandPrimary.opacity(0.35), lineWidth: 0.5)
        }
    }
}
