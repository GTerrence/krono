//
//  WeeklyVelocityChart.swift
//  Krono
//

import Charts
import SwiftUI

struct DailySpend: Identifiable, Equatable, Sendable {
    let id: Int
    let weekday: String
    let amount: Decimal
    let isToday: Bool
}

struct WeeklyVelocityChart: View {
    let days: [DailySpend]

    var body: some View {
        Chart {
            ForEach(days) { day in
                BarMark(x: .value("Day", day.id), y: .value("Spend", day.amount))
                    .foregroundStyle(day.isToday ? Color.brandPrimary : Color.labelTertiary.opacity(0.5))
                    .cornerRadius(KronoTheme.CornerRadius.sm)
            }
        }
        .chartXAxis {
            AxisMarks(values: days.map(\.id)) { value in
                AxisValueLabel {
                    Text(days.first { $0.id == value.as(Int.self) }?.weekday ?? "")
                        .kronoTextStyle(.caption1)
                        .foregroundStyle(Color.labelSecondary)
                }
            }
        }
        .chartYAxis(.hidden)
        .frame(height: 120)
    }
}
