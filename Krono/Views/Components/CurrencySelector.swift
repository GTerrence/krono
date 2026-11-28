//
//  CurrencySelector.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct CurrencySelector: View {
    let currencies: [CurrencyCode]

    @Binding var selection: CurrencyCode

    var isFullWidth = false

    var body: some View {
        Picker("Currency", selection: $selection) {
            ForEach(currencies, id: \.self) { currency in
                Text(currency.rawValue)
                    .tag(currency)
            }
        }
        .pickerStyle(.segmented)
        .fixedSize(horizontal: !isFullWidth, vertical: !isFullWidth)
    }
}
