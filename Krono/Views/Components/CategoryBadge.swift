//
//  CategoryBadge.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct CategoryBadge: View {
    let category: ExpenseCategory

    var body: some View {
        Text(category.displayName)
            .kronoTextStyle(.footnote)
            .foregroundStyle(category.tint)
            .padding(.horizontal, KronoTheme.Spacing.md)
            .padding(.vertical, KronoTheme.Spacing.xs)
            .background(category.tint.opacity(0.15), in: Capsule())
    }
}

#Preview("All Categories") {
    VStack(spacing: KronoTheme.Spacing.sm) {
        ForEach(ExpenseCategory.allCases, id: \.self) { category in
            CategoryBadge(category: category)
        }
    }
    .padding()
    .background(Color.canvasBackground)
}
