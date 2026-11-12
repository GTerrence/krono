//
//  DetailRow.swift
//  Krono
//

import SwiftUI

struct DetailRow<Content: View>: View {
    let systemImage: String
    let tint: Color
    var title: String?

    private let content: Content

    init(
        systemImage: String,
        tint: Color,
        title: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.systemImage = systemImage
        self.tint = tint
        self.title = title
        self.content = content()
    }

    var body: some View {
        HStack(spacing: KronoTheme.Spacing.md) {
            IconTile(systemImage: systemImage, tint: tint, size: .compact)

            if let title {
                Text(title)
                    .kronoTextStyle(.body)
                    .foregroundStyle(Color.labelPrimary)
                    .lineLimit(1)

                Spacer(minLength: KronoTheme.Spacing.sm)
            }

            content
        }
        .padding(.horizontal, KronoTheme.Spacing.lg)
        .padding(.vertical, KronoTheme.Spacing.md)
        .frame(minHeight: 52)
    }
}
