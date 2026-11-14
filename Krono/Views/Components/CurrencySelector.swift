//
//  CurrencySelector.swift
//  Krono
//

import CoreDomain
import SwiftUI

struct CurrencyOption: Identifiable, Hashable, Sendable {
    let code: CurrencyCode
    let title: String

    var id: CurrencyCode {
        code
    }
}

struct CurrencySelector: View {
    let options: [CurrencyOption]

    @Binding var selection: CurrencyCode

    var isFullWidth = false

    var body: some View {
        Picker("Currency", selection: $selection) {
            ForEach(options) { option in
                Text(option.title)
                    .tag(option.code)
            }
        }
        .pickerStyle(.segmented)
        .fixedSize(horizontal: !isFullWidth, vertical: !isFullWidth)
    }
}
