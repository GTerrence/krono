@testable import CoreDomain
import Foundation
import Testing

private func decimal(_ string: String) throws -> Decimal {
    try #require(Decimal(string: string))
}

struct CurrencyCodeTests {
    @Test
    func minorUnitDigitsMatchRealWorldUsage() {
        #expect(CurrencyCode.jpy.minorUnitDigits == 0)
        #expect(CurrencyCode.idr.minorUnitDigits == 0)
        #expect(CurrencyCode.eur.minorUnitDigits == 2)
        #expect(CurrencyCode.sgd.minorUnitDigits == 2)
        #expect(CurrencyCode.sek.minorUnitDigits == 2)
    }

    @Test
    func symbols() {
        #expect(CurrencyCode.jpy.symbol == "¥")
        #expect(CurrencyCode.idr.symbol == "Rp")
        #expect(CurrencyCode.eur.symbol == "€")
        #expect(CurrencyCode.sgd.symbol == "S$")
        #expect(CurrencyCode.sek.symbol == "kr")
    }
}

struct MoneyTests {
    @Test
    func roundsToTwoDigitsUsingBankersRounding() throws {
        let down = try Money(amount: decimal("1.005"), currency: .eur)
        let up = try Money(amount: decimal("1.015"), currency: .eur)
        try #expect(down.amount == decimal("1.00"))
        try #expect(up.amount == decimal("1.02"))
    }

    @Test
    func roundsToZeroDigitsForJPYAndIDR() throws {
        let even = try Money(amount: decimal("1234.5"), currency: .jpy)
        let odd = try Money(amount: decimal("1235.5"), currency: .idr)
        try #expect(even.amount == decimal("1234"))
        try #expect(odd.amount == decimal("1236"))
    }

    @Test
    func acceptsZero() throws {
        let zero = try Money(amount: 0, currency: .sek)
        #expect(zero.amount == 0)
    }

    @Test
    func rejectsNegativeAmount() {
        #expect(throws: MoneyError.negativeAmount) {
            try Money(amount: -1, currency: .eur)
        }
    }

    @Test
    func decodingRejectsNegativeAmount() {
        let json = Data(#"{"amount":-5,"currency":"EUR"}"#.utf8)
        #expect(throws: MoneyError.negativeAmount) {
            try JSONDecoder().decode(Money.self, from: json)
        }
    }

    @Test
    func codableRoundTrip() throws {
        let original = try Money(amount: decimal("12.34"), currency: .sgd)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Money.self, from: data)
        #expect(decoded == original)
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
    func defaultsToUnverifiedWithFreshIdentity() throws {
        let money = try Money(amount: decimal("8.50"), currency: .eur)
        let first = Transaction(merchantName: "Cafe", money: money, category: .foodAndDrink)
        let second = Transaction(merchantName: "Cafe", money: money, category: .foodAndDrink)
        #expect(first.isVerified == false)
        #expect(first.id != second.id)
    }

    @Test
    func hashingIncludesMutableFields() throws {
        let money = try Money(amount: decimal("8.50"), currency: .eur)
        var edited = Transaction(id: UUID(), merchantName: "Cafe", money: money, category: .foodAndDrink)
        let original = edited
        edited.category = .others
        #expect(edited != original)
        #expect(Set([original, edited]).count == 2)
    }

    @Test
    func codableRoundTrip() throws {
        let money = try Money(amount: decimal("250"), currency: .jpy)
        let original = Transaction(merchantName: "Ramen", money: money, category: .foodAndDrink, isVerified: true)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Transaction.self, from: data)
        #expect(decoded == original)
    }
}
