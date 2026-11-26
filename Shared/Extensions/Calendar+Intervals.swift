import Foundation

extension Calendar {
    nonisolated func startOfMonth(for date: Date) -> Date {
        dateInterval(of: .month, for: date)?.start ?? date
    }

    nonisolated func dayInterval(for date: Date) -> DateInterval {
        dateInterval(of: .day, for: date)
            ?? DateInterval(start: startOfDay(for: date), duration: 24 * 60 * 60)
    }
}
