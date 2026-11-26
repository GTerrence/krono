//
//  KronoComponents.swift
//  Krono
//
//  Created by Antigravity on 11/09/26.
//

import CoreDomain
import SwiftUI

struct CurrencyText: View {
    let money: Money
    var isOutflow: Bool
    var isHero: Bool

    private var formattedString: String {
        isOutflow ? money.formattedOutflow : money.formattedDisplay
    }

    private var heroFont: Font {
        if isHero {
            let digitCount = NSDecimalNumber(decimal: money.amount).stringValue.count
            if money.currency == .idr, digitCount > 8 {
                return .numericHeroMobile
            }
            return .numericHero
        } else {
            return .system(.title3, design: .rounded).monospacedDigit().weight(.semibold)
        }
    }

    init(
        money: Money,
        isOutflow: Bool = false,
        isHero: Bool = false
    ) {
        self.money = money
        self.isOutflow = isOutflow
        self.isHero = isHero
    }

    var body: some View {
        Text(formattedString)
            .font(heroFont)
            .foregroundStyle(Color.labelPrimary)
    }
}
