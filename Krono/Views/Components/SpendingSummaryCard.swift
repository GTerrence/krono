//
//  SpendingSummaryCard.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct SpendingSummary: Equatable, Sendable, RedactedPlaceholderProviding {
    static let placeholder = SpendingSummary(
        todaySpend: try! Money(amount: 485_000, currency: .base),
        currencies: CurrencyCode.displayOrder,
        weeklyVelocity: (0 ..< 7).map { index in
            DailySpend(id: index, weekday: "M", amount: Decimal((index + 1) * 100_000), isToday: index == 5)
        },
        dailyAverage: try! Money(amount: 420_000, currency: .base),
        vsYesterdayPercent: -12
    )

    let todaySpend: Money
    let currencies: [CurrencyCode]
    let weeklyVelocity: [DailySpend]
    let dailyAverage: Money
    let vsYesterdayPercent: Int
}

struct SpendingSummaryCard: View {
    let summary: SpendingSummary

    @Binding var selectedCurrency: CurrencyCode

    var body: some View {
        VStack(alignment: .leading, spacing: KronoTheme.Spacing.md) {
            VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
                    Text("Today's Spend")
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelSecondary)

                    CurrencyText(money: summary.todaySpend, isHero: true)
                }

                CurrencySelector(
                    currencies: summary.currencies,
                    selection: $selectedCurrency,
                    isFullWidth: true
                )
            }

            HStack {
                Text("Weekly Velocity")
                    .kronoTextStyle(.footnote)
                    .foregroundStyle(Color.labelSecondary)
                Spacer()
                Label("Avg \(summary.dailyAverage.formattedDisplay)/day", systemImage: "circle.fill")
                    .kronoTextStyle(.footnote)
                    .foregroundStyle(Color.green)
            }

            WeeklyVelocityChart(days: summary.weeklyVelocity)

            trendBadge
        }
        .insetGroupedCard()
    }

    private var trendBadge: some View {
        let isSpendingDown = summary.vsYesterdayPercent <= 0
        let tint: Color = isSpendingDown ? .green : .expense
        let change = summary.vsYesterdayPercent.formatted(.number.sign(strategy: .always()))

        return Label(
            "vs yesterday \(change)%",
            systemImage: isSpendingDown ? "arrow.down.right" : "arrow.up.right"
        )
        .kronoTextStyle(.footnote)
        .foregroundStyle(tint)
        .padding(.horizontal, KronoTheme.Spacing.sm)
        .padding(.vertical, KronoTheme.Spacing.xs)
        .background(tint.opacity(0.15), in: Capsule())
    }
}
