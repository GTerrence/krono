import Foundation

public extension Money {
    var formattedDisplay: String {
        amount.formatted(currency.currencyFormatStyle)
    }

    var formattedAmount: String {
        amount.formatted(currency.amountFormatStyle)
    }

    var formattedOutflow: String {
        amount == .zero ? formattedDisplay : (-amount).formatted(currency.currencyFormatStyle)
    }
}
