//
//  MonthPickerSheet.swift
//  Krono
//

import SwiftUI

struct MonthPickerSheet: View {
    private static let minYear = 2026

    @Environment(\.dismiss) private var dismiss

    @State private var selectedMonthNumber: Int
    @State private var selectedYear: Int

    let selectedMonth: Date
    let currentMonth: Date
    let calendar: Calendar
    let onSelect: (Date) -> Void

    private var currentYear: Int {
        max(Self.minYear, calendar.component(.year, from: currentMonth))
    }

    private var currentMonthNumber: Int {
        calendar.component(.month, from: currentMonth)
    }

    private var yearRange: ClosedRange<Int> {
        Self.minYear ... currentYear
    }

    private var availableMonthNumbers: ClosedRange<Int> {
        let maxMonth = selectedYear == currentYear ? currentMonthNumber : calendar.monthSymbols.count
        return 1 ... max(1, maxMonth)
    }

    private var isCurrentMonthSelected: Bool {
        selectedYear == currentYear && selectedMonthNumber == currentMonthNumber
    }

    private var draftDate: Date {
        let components = DateComponents(year: selectedYear, month: selectedMonthNumber, day: 1)
        let date = calendar.date(from: components) ?? currentMonth
        return calendar.dateInterval(of: .month, for: date)?.start ?? date
    }

    init(
        selectedMonth: Date,
        currentMonth: Date,
        calendar: Calendar = .current,
        onSelect: @escaping (Date) -> Void
    ) {
        self.selectedMonth = selectedMonth
        self.currentMonth = currentMonth
        self.calendar = calendar
        self.onSelect = onSelect

        let maxYear = max(Self.minYear, calendar.component(.year, from: currentMonth))
        let initialYear = min(max(Self.minYear, calendar.component(.year, from: selectedMonth)), maxYear)
        let maxMonth = initialYear == maxYear
            ? calendar.component(.month, from: currentMonth)
            : calendar.monthSymbols.count
        let initialMonth = min(max(1, calendar.component(.month, from: selectedMonth)), max(1, maxMonth))

        _selectedYear = State(initialValue: initialYear)
        _selectedMonthNumber = State(initialValue: initialMonth)
    }

    var body: some View {
        VStack(spacing: KronoTheme.Spacing.md) {
            header

            VStack(spacing: KronoTheme.Spacing.md) {
                HStack(spacing: 0) {
                    Picker("Month", selection: $selectedMonthNumber) {
                        ForEach(availableMonthNumbers, id: \.self) { month in
                            Text(calendar.monthSymbols[month - 1])
                                .tag(month)
                        }
                    }
                    .pickerStyle(.wheel)

                    Picker("Year", selection: $selectedYear) {
                        ForEach(yearRange, id: \.self) { year in
                            Text(String(year))
                                .monospacedDigit()
                                .tag(year)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(width: 110)
                }
                .frame(height: 160)
                .insetGroupedCard(padding: KronoTheme.Spacing.sm)
                .onChange(of: selectedYear) { _, _ in
                    let maxMonth = availableMonthNumbers.upperBound
                    if selectedMonthNumber > maxMonth {
                        selectedMonthNumber = maxMonth
                    }
                }

                Button("Jump to Current Month") {
                    onSelect(currentMonth)
                    dismiss()
                }
                .buttonStyle(.kronoSecondary)
                .disabled(isCurrentMonthSelected)
                .opacity(isCurrentMonthSelected ? 0.45 : 1)
            }
            .padding(.horizontal, KronoTheme.Spacing.margin)
        }
        .padding(.bottom, KronoTheme.Spacing.md)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.canvasBackground)
        .tint(Color.brandPrimary)
    }

    private var header: some View {
        ZStack {
            Text("Select Month")
                .kronoTextStyle(.headline)
                .foregroundStyle(Color.labelPrimary)

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .kronoTextStyle(.body)
                .foregroundStyle(Color.brandPrimary)

                Spacer()

                Button("Done") {
                    onSelect(draftDate)
                    dismiss()
                }
                .kronoTextStyle(.headline)
                .foregroundStyle(Color.brandPrimary)
            }
        }
        .padding(.horizontal, KronoTheme.Spacing.margin)
        .padding(.top, KronoTheme.Spacing.lg)
        .padding(.bottom, KronoTheme.Spacing.xs)
    }
}

#Preview("Light") {
    let calendar = Calendar.current
    let now = Date()
    let currentMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now
    let previousMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth

    MonthPickerSheet(
        selectedMonth: previousMonth,
        currentMonth: currentMonth,
        calendar: calendar
    ) { _ in }
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    let calendar = Calendar.current
    let now = Date()
    let currentMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now

    MonthPickerSheet(
        selectedMonth: currentMonth,
        currentMonth: currentMonth,
        calendar: calendar
    ) { _ in }
        .preferredColorScheme(.dark)
}
