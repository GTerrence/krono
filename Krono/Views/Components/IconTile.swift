//
//  IconTile.swift
//  Krono
//

import SwiftUI

struct IconTile: View {
    enum Size {
        case compact
        case regular

        var dimension: CGFloat {
            switch self {
            case .compact: 32
            case .regular: 44
            }
        }

        var cornerRadius: CGFloat {
            switch self {
            case .compact: KronoTheme.CornerRadius.default
            case .regular: KronoTheme.CornerRadius.md
            }
        }

        var iconSize: CGFloat {
            switch self {
            case .compact: 19
            case .regular: 18
            }
        }

        var tintOpacity: Double {
            switch self {
            case .compact: 0.2
            case .regular: 0.15
            }
        }
    }

    let systemImage: String
    let tint: Color
    var size: Size = .regular

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size.iconSize, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size.dimension, height: size.dimension)
            .background(
                tint.opacity(size.tintOpacity),
                in: RoundedRectangle(cornerRadius: size.cornerRadius, style: .continuous)
            )
    }
}
