//
//  KronoComponents.swift
//  Krono
//
//  Created by Antigravity on 11/09/26.
//

import CoreDomain
import SwiftUI

extension Decimal {
    func formattedCurrency(code: String = "IDR") -> String {
        guard let currency = CurrencyCode(rawValue: code.uppercased()) else {
            return formatted(
                .currency(code: code)
                    .locale(Locale(identifier: "en_US"))
            )
        }

        return formatted(currency.currencyFormatStyle)
    }

    func formattedAmount(code: String = "IDR") -> String {
        guard let currency = CurrencyCode(rawValue: code.uppercased()) else {
            return formatted(
                .number
                    .locale(Locale(identifier: "en_US"))
                    .precision(.fractionLength(2))
            )
        }

        return formatted(currency.amountFormatStyle)
    }
}

struct CurrencyText: View {
    let amount: Decimal
    let currencyCode: String
    var isHero: Bool

    private var formattedString: String {
        amount.formattedCurrency(code: currencyCode)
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

    init(
        amount: Decimal,
        currencyCode: String = "IDR",
        isHero: Bool = false
    ) {
        self.amount = amount
        self.currencyCode = currencyCode.uppercased()
        self.isHero = isHero
    }

    var body: some View {
        Text(formattedString)
            .font(heroFont)
            .foregroundStyle(Color.labelPrimary)
    }
}
