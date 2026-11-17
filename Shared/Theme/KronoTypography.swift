//
//  KronoTypography.swift
//  Krono
//
//  Created by Antigravity on 11/09/26.
//

import SwiftUI

public extension Font {
    static let numericHero = Font.system(size: 40, weight: .bold, design: .rounded).monospacedDigit()
    static let numericHeroMobile = Font.system(size: 32, weight: .bold, design: .rounded).monospacedDigit()

    static let headingLarge = Font.system(size: 34, weight: .bold)
    static let heading1 = Font.system(size: 28, weight: .bold)
    static let heading2 = Font.system(size: 22, weight: .bold)
    static let heading3 = Font.system(size: 20, weight: .semibold)

    static let kronoHeadline = Font.system(size: 17, weight: .semibold)
    static let kronoBody = Font.system(size: 17, weight: .regular)
    static let kronoCallout = Font.system(size: 16, weight: .regular)
    static let kronoSubheadline = Font.system(size: 15, weight: .regular)
    static let kronoFootnote = Font.system(size: 13, weight: .regular)
    static let kronoCaption1 = Font.system(size: 12, weight: .regular)
    static let kronoCaption2 = Font.system(size: 11, weight: .medium)
}

public enum KronoTextStyle: CaseIterable {
    case numericHero
    case numericHeroMobile
    case headingLarge
    case heading1
    case heading2
    case heading3
    case headline
    case body
    case callout
    case subheadline
    case footnote
    case caption1
    case caption2

    public var font: Font {
        switch self {
        case .numericHero:
            .numericHero
        case .numericHeroMobile:
            .numericHeroMobile
        case .headingLarge:
            .headingLarge
        case .heading1:
            .heading1
        case .heading2:
            .heading2
        case .heading3:
            .heading3
        case .headline:
            .kronoHeadline
        case .body:
            .kronoBody
        case .callout:
            .kronoCallout
        case .subheadline:
            .kronoSubheadline
        case .footnote:
            .kronoFootnote
        case .caption1:
            .kronoCaption1
        case .caption2:
            .kronoCaption2
        }
    }

    public var tracking: CGFloat {
        switch self {
        case .numericHero:
            -0.50
        case .numericHeroMobile:
            -0.40
        case .headingLarge:
            0.37
        case .heading1:
            0.36
        case .heading2:
            0.35
        case .heading3:
            0.38
        case .headline:
            -0.41
        case .body:
            -0.41
        case .callout:
            -0.32
        case .subheadline:
            -0.24
        case .footnote:
            -0.08
        case .caption1:
            0.00
        case .caption2:
            0.07
        }
    }

    public var lineSpacing: CGFloat {
        switch self {
        case .numericHero:
            8
        case .numericHeroMobile:
            6
        case .headingLarge:
            7
        case .heading1:
            6
        case .heading2:
            6
        case .heading3:
            5
        case .headline:
            5
        case .body:
            5
        case .callout:
            5
        case .subheadline:
            5
        case .footnote:
            5
        case .caption1:
            4
        case .caption2:
            2
        }
    }
}

public struct KronoTextStyleModifier: ViewModifier {
    public let style: KronoTextStyle

    public func body(content: Content) -> some View {
        content
            .font(style.font)
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
    }
}

public extension View {
    func kronoTextStyle(_ style: KronoTextStyle) -> some View {
        modifier(KronoTextStyleModifier(style: style))
    }

    func sectionHeaderStyle() -> some View {
        font(.system(size: 13, weight: .semibold))
            .tracking(13 * 0.05)
            .textCase(.uppercase)
            .foregroundStyle(Color.labelSecondary)
    }
}
