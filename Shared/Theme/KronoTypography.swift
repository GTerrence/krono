//
//  KronoTypography.swift
//  Krono
//
//  Created by Antigravity on 11/09/26.
//

import SwiftUI

extension Font {
    static let numericHero = Font.system(size: 40, weight: .bold, design: .rounded).monospacedDigit()
    static let numericHeroMobile = Font.system(size: 32, weight: .bold, design: .rounded).monospacedDigit()
}

enum KronoTextStyle {
    case numericHeroMobile
    case headingLarge
    case heading2
    case heading3
    case headline
    case body
    case subheadline
    case footnote
    case caption1
    case caption2

    var font: Font {
        switch self {
        case .numericHeroMobile:
            .numericHeroMobile
        case .headingLarge:
            .system(size: 34, weight: .bold)
        case .heading2:
            .system(size: 22, weight: .bold)
        case .heading3:
            .system(size: 20, weight: .semibold)
        case .headline:
            .system(size: 17, weight: .semibold)
        case .body:
            .system(size: 17, weight: .regular)
        case .subheadline:
            .system(size: 15, weight: .regular)
        case .footnote:
            .system(size: 13, weight: .regular)
        case .caption1:
            .system(size: 12, weight: .regular)
        case .caption2:
            .system(size: 11, weight: .medium)
        }
    }

    var tracking: CGFloat {
        switch self {
        case .numericHeroMobile:
            -0.40
        case .headingLarge:
            0.37
        case .heading2:
            0.35
        case .heading3:
            0.38
        case .headline:
            -0.41
        case .body:
            -0.41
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

    var lineSpacing: CGFloat {
        switch self {
        case .numericHeroMobile:
            6
        case .headingLarge:
            7
        case .heading2:
            6
        case .heading3:
            5
        case .headline:
            5
        case .body:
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

struct KronoTextStyleModifier: ViewModifier {
    let style: KronoTextStyle

    func body(content: Content) -> some View {
        content
            .font(style.font)
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
    }
}

extension View {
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
