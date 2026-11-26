@testable import CoreDomain
import Foundation
import Testing

private func decimal(_ string: String) throws -> Decimal {
    try #require(Decimal(string: string))
}

struct CurrencyCodeTests {
    @Test(arguments: [
        (CurrencyCode.jpy, 0, "¥"),
        (.idr, 0, "Rp"),
        (.eur, 2, "€"),
        (.sgd, 2, "S$"),
        (.sek, 2, "kr"),
    ])
    func minorUnitDigitsAndSymbol(currency: CurrencyCode, digits: Int, symbol: String) {
        #expect(currency.minorUnitDigits == digits)
        #expect(currency.symbol == symbol)
        #expect(currency.previewCurrency == (currency == .idr ? .eur : currency))
    }

    @Test
    func definesBaseForeignAndDisplayOrderCurrencies() {
        #expect(CurrencyCode.base == .idr)
        #expect(CurrencyCode.foreignCurrencies == [.eur, .jpy, .sgd, .sek])
        #expect(CurrencyCode.displayOrder == [.idr, .eur, .jpy, .sgd, .sek])
    }
}

struct MoneyTests {
    @Test(arguments: [
        ("1.005", CurrencyCode.eur, "1.00"),
        ("1.015", .eur, "1.02"),
        ("1234.5", .jpy, "1234"),
        ("1235.5", .idr, "1236"),
    ])
    func roundsToCurrencyDigitsUsingBankersRounding(
        input: String,
        currency: CurrencyCode,
        expected: String
    ) throws {
        let money = try Money(amount: decimal(input), currency: currency)
        try #expect(money.amount == decimal(expected))
    }

    @Test
    func rejectsNegativeAmountButAcceptsZero() throws {
        #expect(throws: MoneyError.negativeAmount) {
            try Money(amount: -1, currency: .eur)
        }
        try #expect(Money(amount: 0, currency: .sek).amount == 0)
    }

    @Test
    func codableRoundTripsAndRejectsNegativeAmountOnDecode() throws {
        let original = try Money(amount: decimal("12.34"), currency: .sgd)
        let data = try JSONEncoder().encode(original)
        try #expect(JSONDecoder().decode(Money.self, from: data) == original)

        let negative = Data(#"{"amount":-5,"currency":"EUR"}"#.utf8)
        #expect(throws: MoneyError.negativeAmount) {
            try JSONDecoder().decode(Money.self, from: negative)
        }
    }

    @Test
    func formatsDisplayAmountAndOutflow() throws {
        let idr = try Money(amount: Decimal(58000), currency: .idr)
        #expect(idr.formattedAmount == "58.000")
        #expect(idr.formattedDisplay == Decimal(58000).formatted(CurrencyCode.idr.currencyFormatStyle))
        #expect(idr.formattedOutflow == Decimal(-58000).formatted(CurrencyCode.idr.currencyFormatStyle))

        let zero = try Money(amount: .zero, currency: .idr)
        #expect(zero.formattedOutflow == zero.formattedDisplay)
    }
}

struct ExpenseCategoryTests {
    @Test
    func hasExactlyFiveCategoriesWithDisplayNames() {
        #expect(ExpenseCategory.allCases.count == 5)
        #expect(ExpenseCategory.foodAndDrink.displayName == "Food & Drink")
        #expect(ExpenseCategory.transport.displayName == "Transport")
        #expect(ExpenseCategory.shopping.displayName == "Shopping")
        #expect(ExpenseCategory.bills.displayName == "Bills")
        #expect(ExpenseCategory.others.displayName == "Others")
    }
}

struct TransactionTests {
    @Test
    func defaultsToUnverifiedWithUniqueIdentity() throws {
        let money = try Money(amount: decimal("8.50"), currency: .eur)
        let first = Transaction(merchantName: "Cafe", money: money, category: .foodAndDrink)
        let second = Transaction(merchantName: "Cafe", money: money, category: .foodAndDrink)
        #expect(first.isVerified == false)
        #expect(first.id != second.id)
    }

    @Test
    func equalityTracksMutableFieldsAndCodableRoundTrips() throws {
        let money = try Money(amount: decimal("8.50"), currency: .eur)
        let original = Transaction(id: UUID(), merchantName: "Cafe", money: money, category: .foodAndDrink)
        var edited = original
        edited.category = .others
        #expect(edited != original)
        #expect(Set([original, edited]).count == 2)

        let data = try JSONEncoder().encode(edited)
        try #expect(JSONDecoder().decode(Transaction.self, from: data) == edited)
    }
}
