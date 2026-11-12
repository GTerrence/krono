import Foundation

public extension CurrencyCode {
    var formattingLocale: Locale {
        Self.formattingLocales[self] ?? Locale(identifier: "en_US")
    }

    var localizedName: String {
        Self.localizedNames[self] ?? rawValue
    }

    var amountFormatStyle: Decimal.FormatStyle {
        .number
            .locale(formattingLocale)
            .precision(.fractionLength(minorUnitDigits))
    }

    var currencyFormatStyle: Decimal.FormatStyle.Currency {
        .currency(code: rawValue)
            .locale(formattingLocale)
    }

    private static let formattingLocales: [CurrencyCode: Locale] = [
        .idr: Locale(identifier: "id_ID"),
        .jpy: Locale(identifier: "ja_JP"),
        .eur: Locale(identifier: "de_DE"),
        .sgd: Locale(identifier: "en_SG"),
        .sek: Locale(identifier: "sv_SE"),
    ]

    private static let localizedNames: [CurrencyCode: String] = Dictionary(
        uniqueKeysWithValues: allCases.map { currency in
            (currency, Locale.current.localizedString(forCurrencyCode: currency.rawValue) ?? currency.rawValue)
        }
    )
}
