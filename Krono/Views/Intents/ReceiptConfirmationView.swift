//
//  ReceiptConfirmationView.swift
//  Krono
//

import AppIntents
import CoreDomain
import SwiftUI
import UIKit

struct ReceiptConfirmationView: View {
    private enum Layout {
        static let thumbnailWidth: CGFloat = 36
        static let thumbnailHeight: CGFloat = 44
        static let receiptIconSize: CGFloat = 12
        static let fallbackIconSize: CGFloat = 16
        static let statusIconSize: CGFloat = 15
        static let secondaryActionHeight: CGFloat = 40
    }

    private enum DetailRowKind: CaseIterable {
        case amount
        case merchant
        case category
        case time

        var title: String {
            switch self {
            case .amount: "Amount"
            case .merchant: "Merchant"
            case .category: "Category"
            case .time: "Time"
            }
        }
    }

    let draftID: String
    let merchant: String
    let amount: Decimal
    let currencyCode: String
    var convertedAmount: String?
    let category: ExpenseCategory
    let capturedAt: Date
    let needsVerification: Bool
    let isSaved: Bool
    let thumbnailData: Data?
    let editURL: URL?

    private var positiveAmount: Decimal {
        abs(amount)
    }

    private var signedAmount: Decimal {
        -positiveAmount
    }

    private var bannerAmountText: String {
        let primary = positiveAmount.formattedCurrency(code: currencyCode)
        guard let convertedAmount, !convertedAmount.isEmpty else { return primary }
        return "\(primary) ≈ \(convertedAmount)"
    }

    private var thumbnailImage: UIImage? {
        guard let thumbnailData else { return nil }
        return UIImage(data: thumbnailData)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: KronoTheme.Spacing.md) {
            detectedReceiptBanner
            extractedDetailsCard

            if needsVerification, !isSaved {
                verificationBanner
            }

            footerSection
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var detectedReceiptBanner: some View {
        HStack(spacing: KronoTheme.Spacing.md) {
            receiptThumbnail

            VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
                HStack(spacing: KronoTheme.Spacing.xs) {
                    Image(systemName: "receipt")
                        .font(.system(size: Layout.receiptIconSize, weight: .semibold))
                        .foregroundStyle(Color.brandPrimary)

                    Text("Detected Receipt")
                        .kronoTextStyle(.caption1)
                        .foregroundStyle(Color.labelSecondary)
                }

                Text(merchant)
                    .kronoTextStyle(.headline)
                    .foregroundStyle(Color.labelPrimary)
                    .lineLimit(1)

                Text(bannerAmountText)
                    .kronoTextStyle(.caption2)
                    .foregroundStyle(Color.labelSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .insetGroupedCard(cornerRadius: KronoTheme.CornerRadius.lg, padding: KronoTheme.Spacing.sm)
    }

    @ViewBuilder
    private var receiptThumbnail: some View {
        if let thumbnailImage {
            Image(uiImage: thumbnailImage)
                .resizable()
                .scaledToFill()
                .frame(width: Layout.thumbnailWidth, height: Layout.thumbnailHeight)
                .clipShape(RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.default, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.default, style: .continuous)
                        .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
                )
        } else {
            Image(systemName: "receipt")
                .font(.system(size: Layout.fallbackIconSize, weight: .semibold))
                .foregroundStyle(Color.brandPrimary)
                .frame(width: Layout.thumbnailWidth, height: Layout.thumbnailHeight)
                .background(
                    Color.brandPrimary.opacity(0.12),
                    in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.default, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.default, style: .continuous)
                        .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
                )
        }
    }

    private var extractedDetailsCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(DetailRowKind.allCases.enumerated()), id: \.element) { index, rowKind in
                if index > 0 {
                    Divider()
                }
                detailRow(for: rowKind)
            }
        }
        .insetGroupedCard(cornerRadius: KronoTheme.CornerRadius.lg, padding: 0)
    }

    private var verificationBanner: some View {
        HStack(spacing: KronoTheme.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: Layout.statusIconSize, weight: .semibold))
                .foregroundStyle(Color.warningAlert)

            Text("Please verify this amount")
                .kronoTextStyle(.footnote)
                .foregroundStyle(Color.warningAlert)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, KronoTheme.Spacing.md)
        .padding(.vertical, KronoTheme.Spacing.sm)
        .background(
            Color.warningAlert.opacity(0.12),
            in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.md, style: .continuous)
        )
    }

    @ViewBuilder
    private var footerSection: some View {
        if isSaved {
            savedBanner
        } else {
            VStack(spacing: KronoTheme.Spacing.sm) {
                Button(intent: SaveExpenseDraftIntent(
                    draftID: draftID,
                    merchant: merchant,
                    amountString: positiveAmount.description,
                    currencyCode: currencyCode,
                    categoryRawValue: category.rawValue,
                    capturedAt: capturedAt
                )) {
                    Label("Save Expense", systemImage: "checkmark.circle.fill")
                }
                .buttonStyle(.kronoPrimary)

                if let editURL {
                    Link(destination: editURL) {
                        Label("Edit Details", systemImage: "pencil")
                            .kronoTextStyle(.subheadline)
                            .foregroundStyle(Color.brandPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: Layout.secondaryActionHeight)
                            .background(
                                Color(uiColor: .systemGray5),
                                in: RoundedRectangle(
                                    cornerRadius: KronoTheme.CornerRadius.md,
                                    style: .continuous
                                )
                            )
                    }
                }
            }
        }
    }

    private var savedBanner: some View {
        HStack(spacing: KronoTheme.Spacing.sm) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: Layout.statusIconSize, weight: .semibold))
                .foregroundStyle(Color.income)

            Text("Saved to \(category.displayName)")
                .kronoTextStyle(.headline)
                .foregroundStyle(Color.income)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, KronoTheme.Spacing.lg)
        .padding(.vertical, KronoTheme.Spacing.md)
        .background(
            Color.income.opacity(0.12),
            in: RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.md, style: .continuous)
        )
    }

    @ViewBuilder
    private func detailRow(for kind: DetailRowKind) -> some View {
        switch kind {
        case .amount:
            KeyValueRow(title: kind.title) {
                VStack(alignment: .trailing, spacing: 2) {
                    CurrencyText(amount: signedAmount, currencyCode: currencyCode)
                    if let convertedAmount, !convertedAmount.isEmpty {
                        Text("≈ \(convertedAmount)")
                            .kronoTextStyle(.caption1)
                            .foregroundStyle(Color.labelSecondary)
                            .monospacedDigit()
                    }
                }
            }
        case .merchant:
            KeyValueRow(title: kind.title) {
                Text(merchant)
                    .kronoTextStyle(.body)
                    .foregroundStyle(Color.labelPrimary)
                    .lineLimit(1)
            }
        case .category:
            KeyValueRow(title: kind.title) {
                CategoryBadge(category: category)
            }
        case .time:
            KeyValueRow(title: kind.title) {
                Text(capturedAt, format: .dateTime.hour().minute())
                    .kronoTextStyle(.body)
                    .foregroundStyle(Color.labelPrimary)
                    .monospacedDigit()
            }
        }
    }
}

private struct KeyValueRow<Content: View>: View {
    let title: String

    private let content: Content

    init(
        title: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        HStack(spacing: KronoTheme.Spacing.md) {
            Text(title)
                .kronoTextStyle(.subheadline)
                .foregroundStyle(Color.labelSecondary)
                .lineLimit(1)

            Spacer(minLength: KronoTheme.Spacing.sm)

            content
        }
        .padding(.horizontal, KronoTheme.Spacing.md)
        .padding(.vertical, KronoTheme.Spacing.sm)
    }
}

#Preview("Ready - Dark") {
    ReceiptConfirmationView(
        draftID: "preview-1",
        merchant: "Starbucks Reserve",
        amount: Decimal(58000),
        currencyCode: "IDR",
        convertedAmount: "3,41 €",
        category: .foodAndDrink,
        capturedAt: Date(),
        needsVerification: false,
        isSaved: false,
        thumbnailData: nil,
        editURL: nil
    )
    .padding()
    .preferredColorScheme(.dark)
}

#Preview("Needs Verification - Light") {
    ReceiptConfirmationView(
        draftID: "preview-2",
        merchant: "GoPay Merchant",
        amount: Decimal(125_000),
        currencyCode: "IDR",
        convertedAmount: "7,35 €",
        category: .transport,
        capturedAt: Date(),
        needsVerification: true,
        isSaved: false,
        thumbnailData: nil,
        editURL: nil
    )
    .padding()
    .preferredColorScheme(.light)
}

#Preview("Saved - Dark") {
    ReceiptConfirmationView(
        draftID: "preview-3",
        merchant: "Starbucks Reserve",
        amount: Decimal(58000),
        currencyCode: "IDR",
        convertedAmount: "3,41 €",
        category: .foodAndDrink,
        capturedAt: Date(),
        needsVerification: false,
        isSaved: true,
        thumbnailData: nil,
        editURL: nil
    )
    .padding()
    .preferredColorScheme(.dark)
}
