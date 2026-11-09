//
//  KronoThemePreview.swift
//  Krono
//
//  Created by Antigravity on 11/09/26.
//

import SwiftUI

struct KronoThemePreview: View {
    @State private var counter = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: KronoTheme.Spacing.xl) {
                    VStack(alignment: .leading, spacing: KronoTheme.Spacing.xs) {
                        Text("Current Balance")
                            .font(.kronoSubheadline)
                            .foregroundStyle(Color.labelSecondary)

                        CurrencyText(amount: Decimal(1_450_000), currencyCode: "IDR", isHero: true)

                        Text("Extended figure (downscales when > 8 digits):")
                            .font(.kronoFootnote)
                            .foregroundStyle(Color.labelTertiary)

                        CurrencyText(amount: Decimal(125_750_000), currencyCode: "IDR", isHero: true)
                    }
                    .insetGroupedCard()

                    VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
                        Text("Typography")
                            .sectionHeaderStyle()

                        VStack(alignment: .leading, spacing: KronoTheme.Spacing.md) {
                            Text("Heading Large (34pt)")
                                .font(.headingLarge)

                            Text("Heading 1 (28pt)")
                                .font(.heading1)

                            Text("Heading 2 (22pt)")
                                .font(.heading2)

                            Text("Heading 3 (20pt)")
                                .font(.heading3)

                            Text("Headline (17pt semibold)")
                                .font(.kronoHeadline)

                            Text("Body text following 17pt regular line spacing and tracking.")
                                .font(.kronoBody)
                                .foregroundStyle(Color.labelSecondary)

                            Text("Footnote metadata label (13pt)")
                                .font(.kronoFootnote)
                                .foregroundStyle(Color.labelTertiary)
                        }
                        .insetGroupedCard()
                    }

                    VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
                        Text("Color Tokens")
                            .sectionHeaderStyle()

                        VStack(spacing: KronoTheme.Spacing.sm) {
                            ColorRow(name: "Brand Primary", color: .brandPrimary)
                            ColorRow(name: "Income / Positive", color: .income)
                            ColorRow(name: "Expense / Negative", color: .expense)
                            ColorRow(name: "Warning / Alert", color: .warningAlert)
                            ColorRow(name: "Card Surface", color: .cardSurface)
                        }
                        .insetGroupedCard()
                    }

                    VStack(alignment: .leading, spacing: KronoTheme.Spacing.sm) {
                        Text("Buttons & Actions")
                            .sectionHeaderStyle()

                        VStack(spacing: KronoTheme.Spacing.md) {
                            Button("Save Transaction") {
                                counter += 1
                            }
                            .buttonStyle(.kronoPrimary)

                            Button("Cancel") {
                                counter = 0
                            }
                            .buttonStyle(.kronoSecondary)

                            HStack {
                                Text("Floating Action Button:")
                                    .font(.kronoBody)
                                    .foregroundStyle(Color.labelSecondary)

                                Spacer()

                                Button {
                                    counter += 1
                                } label: {
                                    Image(systemName: "plus")
                                }
                                .buttonStyle(.kronoFAB)
                            }
                            .padding(.top, KronoTheme.Spacing.xs)
                        }
                        .insetGroupedCard()
                    }
                }
                .padding(.horizontal, KronoTheme.Spacing.margin)
                .padding(.vertical, KronoTheme.Spacing.lg)
            }
            .background(Color.canvasBackground)
            .navigationTitle("Cupertino Ledger")
        }
    }
}

private struct ColorRow: View {
    let name: String
    let color: Color

    var body: some View {
        HStack {
            Circle()
                .fill(color)
                .frame(width: 20, height: 20)
                .overlay(
                    Circle()
                        .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
                )

            Text(name)
                .font(.kronoBody)
                .foregroundStyle(Color.labelPrimary)

            Spacer()
        }
    }
}

#Preview("Cupertino Ledger - Light") {
    KronoThemePreview()
}

#Preview("Cupertino Ledger - Dark") {
    KronoThemePreview()
        .preferredColorScheme(.dark)
}
