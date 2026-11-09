//
//  KronoComponents.swift
//  Krono
//
//  Created by Antigravity on 11/09/26.
//

import SwiftUI

public struct KronoPrimaryButtonStyle: ButtonStyle {
    public var isFullWidth: Bool

    public init(isFullWidth: Bool = true) {
        self.isFullWidth = isFullWidth
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.kronoHeadline)
            .foregroundStyle(.white)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .frame(height: 50)
            .padding(.horizontal, isFullWidth ? 0 : KronoTheme.Spacing.lg)
            .background(Color.brandPrimary)
            .clipShape(RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.md, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

public struct KronoSecondaryButtonStyle: ButtonStyle {
    public var isFullWidth: Bool

    public init(isFullWidth: Bool = true) {
        self.isFullWidth = isFullWidth
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.kronoHeadline)
            .foregroundStyle(Color.brandPrimary)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .frame(height: 50)
            .padding(.horizontal, isFullWidth ? 0 : KronoTheme.Spacing.lg)
            .background(Color(uiColor: .systemGray5))
            .clipShape(RoundedRectangle(cornerRadius: KronoTheme.CornerRadius.md, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

public struct KronoFloatingActionButtonStyle: ButtonStyle {
    public init() { }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 24, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 56, height: 56)
            .background(Color.brandPrimary)
            .clipShape(Circle())
            .shadow(
                color: Color.black.opacity(configuration.isPressed ? 0.08 : 0.16),
                radius: configuration.isPressed ? 4 : 8,
                y: configuration.isPressed ? 2 : 4
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .opacity(configuration.isPressed ? 0.90 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

public extension ButtonStyle where Self == KronoPrimaryButtonStyle {
    static var kronoPrimary: KronoPrimaryButtonStyle {
        KronoPrimaryButtonStyle(isFullWidth: true)
    }

    static func kronoPrimary(isFullWidth: Bool) -> KronoPrimaryButtonStyle {
        KronoPrimaryButtonStyle(isFullWidth: isFullWidth)
    }
}

public extension ButtonStyle where Self == KronoSecondaryButtonStyle {
    static var kronoSecondary: KronoSecondaryButtonStyle {
        KronoSecondaryButtonStyle(isFullWidth: true)
    }

    static func kronoSecondary(isFullWidth: Bool) -> KronoSecondaryButtonStyle {
        KronoSecondaryButtonStyle(isFullWidth: isFullWidth)
    }
}

public extension ButtonStyle where Self == KronoFloatingActionButtonStyle {
    static var kronoFAB: KronoFloatingActionButtonStyle {
        KronoFloatingActionButtonStyle()
    }
}

public struct KronoCardModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var padding: CGFloat

    public init(
        cornerRadius: CGFloat = KronoTheme.CornerRadius.lg,
        padding: CGFloat = KronoTheme.Spacing.lg
    ) {
        self.cornerRadius = cornerRadius
        self.padding = padding
    }

    public func body(content: Content) -> some View {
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

public extension View {
    func insetGroupedCard(
        cornerRadius: CGFloat = KronoTheme.CornerRadius.lg,
        padding: CGFloat = KronoTheme.Spacing.lg
    ) -> some View {
        modifier(KronoCardModifier(cornerRadius: cornerRadius, padding: padding))
    }
}

public struct CurrencyText: View {
    public let amount: Decimal
    public let currencyCode: String
    public var isHero: Bool

    private var formattedString: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode

        switch currencyCode {
        case "IDR":
            formatter.currencySymbol = "Rp "
            formatter.maximumFractionDigits = 0
            formatter.minimumFractionDigits = 0
        case "JPY":
            formatter.currencySymbol = "¥"
            formatter.maximumFractionDigits = 0
            formatter.minimumFractionDigits = 0
        case "EUR":
            formatter.currencySymbol = "€ "
            formatter.maximumFractionDigits = 2
            formatter.minimumFractionDigits = 2
        case "SGD":
            formatter.currencySymbol = "S$ "
            formatter.maximumFractionDigits = 2
            formatter.minimumFractionDigits = 2
        case "SEK":
            formatter.currencySymbol = "kr "
            formatter.maximumFractionDigits = 2
            formatter.minimumFractionDigits = 2
        default:
            formatter.maximumFractionDigits = 2
            formatter.minimumFractionDigits = 2
        }

        return formatter.string(from: amount as NSDecimalNumber) ?? "\(amount)"
    }

    private var heroFont: Font {
        if isHero {
            let digitCount = NSDecimalNumber(decimal: amount).stringValue.count
            if currencyCode == "IDR", digitCount > 8 {
                return .numericHeroMobile
            }
            return .numericHero
        } else {
            return .system(.title3, design: .rounded).monospacedDigit().weight(.semibold)
        }
    }

    public init(
        amount: Decimal,
        currencyCode: String = "IDR",
        isHero: Bool = false
    ) {
        self.amount = amount
        self.currencyCode = currencyCode.uppercased()
        self.isHero = isHero
    }

    public var body: some View {
        Text(formattedString)
            .font(heroFont)
            .foregroundStyle(Color.labelPrimary)
    }
}
