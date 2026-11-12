//
//  CurrencyCode+Presentation.swift
//  Krono
//

import CoreDomain
import Foundation

extension CurrencyCode {
    var formattingLocale: Locale {
        switch self {
        case .idr: Locale(identifier: "id_ID")
        case .jpy: Locale(identifier: "ja_JP")
        case .eur: Locale(identifier: "de_DE")
        case .sgd: Locale(identifier: "en_SG")
        case .sek: Locale(identifier: "sv_SE")
        }
    }
}
