//
//  Money+Formatting.swift
//  Krono
//

import CoreDomain

extension Money {
    var formattedDisplay: String {
        amount.formattedCurrency(code: currency.rawValue)
    }
}
