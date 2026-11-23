//
//  EditTransactionSheet.swift
//  Krono
//

import CoreDomain
import Foundation
import SwiftUI

struct EditTransactionSheet: View {
    private enum DetailRowKind {
        case merchant
        case date

        var systemImage: String {
            switch self {
            case .merchant: "storefront.fill"
            case .date: "calendar"
            }
        }

        var tint: Color {
            switch self {
            case .merchant: .brandPrimary
            case .date: .green
            }
        }
    }

    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: EditTransactionViewModel

    init(viewModel: EditTransactionViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: KronoTheme.Spacing.sm) {
            header

            ScrollView {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                    amountCard

                    section(title: "Details") {
                        detailsCard
                    }

                    section(title: "Currency & Multi-Rate") {
                        currencyCard
                    }

                    if !viewModel.isNewDraft {
                        deleteButton
                    }
                }
                .padding(.horizontal, KronoTheme.Spacing.margin)
                .padding(.bottom, KronoTheme.Spacing.xl)
            }
        }
        .background(Color.canvasBackground)
        .tint(Color.brandPrimary)
        .task {
            await viewModel.loadConversionsIfNeeded()
        }
        .confirmationDialog(
            "Delete Expense?",
            isPresented: $viewModel.isDeleteConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Delete Expense", role: .destructive) {
                Task {
                    if await viewModel.delete() {
                        dismiss()
                    }
                }
            }
            .disabled(viewModel.isSaving)
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This expense will be permanently removed from your ledger.")
        }
        .alert(
            viewModel.isNewDraft ? "Unable to Save Expense" : "Unable to Update Expense",
            isPresented: $viewModel.isErrorPresented
        ) {
            Button("OK", role: .cancel) {
                viewModel.clearError()
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var header: some View {
        ZStack {
            Text(viewModel.isNewDraft ? "New Expense" : "Edit Transaction")
                .kronoTextStyle(.headline)
                .foregroundStyle(Color.labelPrimary)

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .kronoTextStyle(.body)
                .foregroundStyle(Color.brandPrimary)
                .disabled(viewModel.isSaving)

                Spacer()

                Button("Done") {
                    Task {
                        if await viewModel.save() {
                            dismiss()
                        }
                    }
                }
                .kronoTextStyle(.headline)
                .foregroundStyle(viewModel.canSave && !viewModel.isSaving ? Color.brandPrimary : Color.labelTertiary)
                .disabled(!viewModel.canSave || viewModel.isSaving)
            }
        }
        .padding(.horizontal, KronoTheme.Spacing.margin)
        .padding(.vertical, KronoTheme.Spacing.md)
    }

    private var amountCard: some View {
        VStack(spacing: KronoTheme.Spacing.sm) {
            Text("Amount Paid")
                .sectionHeaderStyle()

            HStack(alignment: .firstTextBaseline, spacing: KronoTheme.Spacing.sm) {
                Text(viewModel.baseCurrency.symbol)
                    .kronoTextStyle(.heading3)
                    .foregroundStyle(Color.labelSecondary)

                if let selectedConversion = viewModel.selectedConversion {
                    Text(selectedConversion.amount.formattedAmount(code: viewModel.baseCurrency.rawValue))
                        .kronoTextStyle(.numericHeroMobile)
                        .foregroundStyle(Color.labelPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                } else {
                    TextField("0", text: $viewModel.amountText)
                        .kronoTextStyle(.numericHeroMobile)
                        .foregroundStyle(Color.labelPrimary)
                        .multilineTextAlignment(.center)
                        .frame(width: 200)
                        .keyboardType(.decimalPad)
                }
            }
            .frame(maxWidth: .infinity)

            if !viewModel.conversionTexts.isEmpty {
                Text(viewModel.conversionTexts.joined(separator: " · "))
                    .kronoTextStyle(.footnote)
                    .foregroundStyle(Color.labelSecondary)
                    .lineLimit(1)
                    .padding(.horizontal, KronoTheme.Spacing.md)
                    .padding(.vertical, KronoTheme.Spacing.xs)
                    .background(Color.canvasBackground, in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
                    )
            }
        }
        .frame(maxWidth: .infinity)
        .insetGroupedCard()
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            DetailRow(
                systemImage: DetailRowKind.merchant.systemImage,
                tint: DetailRowKind.merchant.tint
            ) {
                TextField("Merchant", text: $viewModel.merchantName)
                    .kronoTextStyle(.body)
                    .foregroundStyle(Color.labelPrimary)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)

                if !viewModel.merchantName.isEmpty {
                    Button {
                        viewModel.merchantName = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(Color.labelSecondary)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear merchant")
                }
            }

            rowDivider

            DetailRow(
                systemImage: viewModel.category.symbolName,
                tint: viewModel.category.tint,
                title: "Category"
            ) {
                Menu {
                    ForEach(ExpenseCategory.allCases, id: \.self) { option in
                        Button {
                            viewModel.category = option
                        } label: {
                            if option == viewModel.category {
                                Label(option.displayName, systemImage: "checkmark")
                            } else {
                                Text(option.displayName)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: KronoTheme.Spacing.xs) {
                        Text(viewModel.category.displayName)
                            .kronoTextStyle(.body)
                            .foregroundStyle(Color.labelPrimary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.labelTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            rowDivider

            DetailRow(
                systemImage: DetailRowKind.date.systemImage,
                tint: DetailRowKind.date.tint,
                title: "Date & Time"
            ) {
                Text(viewModel.dateChipText)
                    .kronoTextStyle(.subheadline)
                    .foregroundStyle(Color.labelSecondary)
                    .lineLimit(1)
            }
        }
        .insetGroupedCard(padding: 0)
    }

    private var currencyCard: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: KronoTheme.Spacing.md) {
                HStack {
                    Text("Base Currency")
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelPrimary)

                    Spacer()

                    Text("Selected: \(viewModel.baseCurrency.localizedName)")
                        .kronoTextStyle(.caption1)
                        .foregroundStyle(Color.labelSecondary)
                }

                CurrencySelector(
                    options: viewModel.currencyOptions,
                    selection: $viewModel.baseCurrency,
                    isFullWidth: true
                )
            }
            .padding(KronoTheme.Spacing.md)

            Divider()

            HStack(spacing: KronoTheme.Spacing.md) {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
                    Text("Auto-convert")
                        .kronoTextStyle(.body)
                        .foregroundStyle(Color.labelPrimary)
                    Text("Updated hourly from Frankfurt feed")
                        .kronoTextStyle(.caption1)
                        .foregroundStyle(Color.labelSecondary)
                }

                Spacer(minLength: KronoTheme.Spacing.sm)

                Toggle("Auto-convert", isOn: $viewModel.autoConverts)
                    .labelsHidden()
                    .tint(Color.green)
            }
            .padding(.horizontal, KronoTheme.Spacing.lg)
            .padding(.vertical, KronoTheme.Spacing.md)

            if let marketRateText = viewModel.marketRateText {
                Divider()

                HStack {
                    Text("Market Rate")
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelSecondary)

                    Spacer()

                    Text(marketRateText)
                        .kronoTextStyle(.subheadline)
                        .foregroundStyle(Color.labelPrimary)
                        .monospacedDigit()
                }
                .padding(.horizontal, KronoTheme.Spacing.lg)
                .padding(.vertical, KronoTheme.Spacing.md)
                .background(Color.canvasBackground.opacity(0.35))
            }
        }
        .insetGroupedCard(padding: 0)
    }

    private var deleteButton: some View {
        Button(role: .destructive) {
            viewModel.isDeleteConfirmationPresented = true
        } label: {
            Label("Delete Expense", systemImage: "trash")
                .kronoTextStyle(.headline)
                .foregroundStyle(Color.expense)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 50)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isSaving)
        .insetGroupedCard(padding: 0)
    }

    private var rowDivider: some View {
        Divider()
            .padding(.leading, 60)
    }

    private func section(
        title: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
            Text(title)
                .sectionHeaderStyle()
                .padding(.horizontal, KronoTheme.Spacing.md)

            content()
        }
    }
}

#Preview("Light") {
    EditTransactionSheet(viewModel: DIContainer.previewEditTransactionViewModel())
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    EditTransactionSheet(viewModel: DIContainer.previewEditTransactionViewModel())
        .preferredColorScheme(.dark)
}
