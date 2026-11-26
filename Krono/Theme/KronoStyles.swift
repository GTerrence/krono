//
//  KronoStyles.swift
//  Krono
//

import SwiftUI

struct KronoButtonStyle: ButtonStyle {
    enum Variant {
        case primary
        case secondary

        var foregroundColor: Color {
            switch self {
            case .primary: .white
            case .secondary: .brandPrimary
            }
        }

        var backgroundColor: Color {
            switch self {
            case .primary: .brandPrimary
            case .secondary: Color(uiColor: .systemGray5)
            }
        }
    }

    let variant: Variant

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(KronoTextStyle.headline.font)
            .foregroundStyle(variant.foregroundColor)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(variant.backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.md, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == KronoButtonStyle {
    static var kronoPrimary: KronoButtonStyle {
        KronoButtonStyle(variant: .primary)
    }

    static var kronoSecondary: KronoButtonStyle {
        KronoButtonStyle(variant: .secondary)
    }
}

struct KronoCardModifier: ViewModifier {
    var cornerRadius: CGFloat = KronoTheme.CornerRadius.lg
    var padding: CGFloat = KronoTheme.Spacing.lg

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.hairlineBorder, lineWidth: 0.5)
            )
    }
}

extension View {
    func insetGroupedCard(
        cornerRadius: CGFloat = KronoTheme.CornerRadius.lg,
        padding: CGFloat = KronoTheme.Spacing.lg
    ) -> some View {
        modifier(KronoCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}
