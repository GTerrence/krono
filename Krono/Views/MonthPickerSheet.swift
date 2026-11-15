//
//  MonthPickerSheet.swift
//  Krono
//

import SwiftUI
import UIKit

struct MonthPickerSheet: View {
    private static let minYear = 2026

    @Environment(\.dismiss) private var dismiss

    @State private var draftMonth: Date

    let selectedMonth: Date
    let currentMonth: Date
    let calendar: Calendar
    let onSelect: (Date) -> Void

    private var minimumDate: Date {
        let components = DateComponents(year: Self.minYear, month: 1, day: 1)
        return calendar.date(from: components) ?? currentMonth
    }

    private var maximumDate: Date {
        guard let interval = calendar.dateInterval(of: .month, for: currentMonth) else {
            return currentMonth
        }
        return interval.end.addingTimeInterval(-1)
    }

    private var isCurrentMonthSelected: Bool {
        calendar.isDate(draftMonth, equalTo: currentMonth, toGranularity: .month)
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

        let minStart = calendar.date(from: DateComponents(year: Self.minYear, month: 1, day: 1)) ?? currentMonth
        let normalizedCurrent = calendar.dateInterval(of: .month, for: currentMonth)?.start ?? currentMonth
        let normalizedSelected = calendar.dateInterval(of: .month, for: selectedMonth)?.start ?? selectedMonth
        let initialMonth = min(max(normalizedSelected, minStart), normalizedCurrent)
        _draftMonth = State(initialValue: initialMonth)
    }

    var body: some View {
        VStack(spacing: KronoTheme.Spacing.md) {
            header

            VStack(spacing: KronoTheme.Spacing.md) {
                YearMonthDatePicker(
                    selection: $draftMonth,
                    minimumDate: minimumDate,
                    maximumDate: maximumDate,
                    calendar: calendar
                )
                .insetGroupedCard(padding: KronoTheme.Spacing.xs)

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
                    onSelect(draftMonth)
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

private struct YearMonthDatePicker: UIViewRepresentable {
    final class Coordinator: NSObject {
        private let selection: Binding<Date>
        private let calendar: Calendar

        init(selection: Binding<Date>, calendar: Calendar) {
            self.selection = selection
            self.calendar = calendar
        }

        @objc
        func valueChanged(_ sender: UIDatePicker) {
            let normalized = calendar.dateInterval(of: .month, for: sender.date)?.start ?? sender.date
            selection.wrappedValue = normalized
        }
    }

    @Binding var selection: Date

    let minimumDate: Date
    let maximumDate: Date
    let calendar: Calendar

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, calendar: calendar)
    }

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .yearAndMonth
        picker.preferredDatePickerStyle = .wheels
        picker.calendar = calendar
        picker.minimumDate = minimumDate
        picker.maximumDate = maximumDate
        picker.date = selection
        picker.addTarget(context.coordinator, action: #selector(Coordinator.valueChanged(_:)), for: .valueChanged)
        return picker
    }

    func updateUIView(_ uiView: UIDatePicker, context _: Context) {
        uiView.calendar = calendar
        uiView.minimumDate = minimumDate
        uiView.maximumDate = maximumDate
        if !calendar.isDate(uiView.date, equalTo: selection, toGranularity: .month) {
            uiView.setDate(selection, animated: true)
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIDatePicker, context _: Context) -> CGSize? {
        let intrinsic = uiView.intrinsicContentSize
        return CGSize(width: proposal.width ?? intrinsic.width, height: intrinsic.height)
    }
}

#Preview {
    let calendar = Calendar.current
    let now = Date()
    let currentMonth = calendar.dateInterval(of: .month, for: now)?.start ?? now
    let previousMonth = calendar.date(byAdding: .month, value: -1, to: currentMonth) ?? currentMonth

    MonthPickerSheet(
        selectedMonth: previousMonth,
        currentMonth: currentMonth,
        calendar: calendar
    ) { _ in }
        .preferredColorScheme(.dark)
}
