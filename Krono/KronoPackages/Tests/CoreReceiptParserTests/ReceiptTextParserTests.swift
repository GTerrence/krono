import CoreDomain
@testable import CoreReceiptParser
import Foundation
import Testing

private func lines(_ texts: [String], confidence: Float = 1) -> [RecognizedLine] {
    texts.map { RecognizedLine(text: $0, confidence: confidence) }
}

@Test(arguments: [
    ("Rp 45.000", 45000, CurrencyCode.idr),
    ("Rp66.000", 66000, .idr),
    ("Total Tagihan Rp 218.000", 218_000, .idr),
    ("Rp 92.200,00", 92200, .idr),
    ("IDR 10,000.00", 10000, .idr),
    ("€2.65", Decimal(string: "2.65")!, .eur),
    ("€2.5", Decimal(string: "2.5")!, .eur),
    ("EUR 2.65", Decimal(string: "2.65")!, .eur),
    ("EUR 2.300,50", Decimal(string: "2300.50")!, .eur),
    ("S$12.34", Decimal(string: "12.34")!, .sgd),
    ("SGD 12.34", Decimal(string: "12.34")!, .sgd),
    ("¥1,200", 1200, .jpy),
    ("JPY 1,200", 1200, .jpy),
    ("SEK 45.00", 45, .sek),
    ("45,00 kr", 45, .sek),
    ("45.00 SEK", 45, .sek),
])
func parsesSingleFormatAmounts(text: String, expected: Decimal, currency: CurrencyCode) throws {
    let parsed = ReceiptTextParser.parse(lines([text]))
    #expect(try Money(amount: expected, currency: currency) == parsed.money)
    #expect(!parsed.isLowConfidence)
}

@Test
func selectsWinningAmountByContextCurrencyAndPosition() throws {
    let withSubtotal = ReceiptTextParser.parse(lines(["Subtotal Rp 45.000", "Total Rp 45.500"]))
    #expect(try Money(amount: 45500, currency: .idr) == withSubtotal.money)

    // The grouped digits inside a decimal total are the same amount, not a rival total.
    let decimalTotal = ReceiptTextParser.parse(lines(["Total €1.234,56"]))
    #expect(try Money(amount: #require(Decimal(string: "1234.56")), currency: .eur) == decimalTotal.money)
    #expect(!decimalTotal.isLowConfidence)

    // Flattened two-column receipts list the total last as bare groups; negatives never win.
    let flattened = ReceiptTextParser.parse(
        lines(["Price", "235.000", "Handling fee", "49.400", "-66.400", "218.000", "218.000"])
    )
    #expect(try Money(amount: 218_000, currency: .idr) == flattened.money)

    // The keyword can sit on the previous line; both mangled ("-RD21.500") and signed outflow
    // ("-Rp21.500") prefixes resolve when no positive amount exists on the receipt.
    let mangled = ReceiptTextParser.parse(lines(["Payment Details", "-RD21.500"]))
    #expect(try Money(amount: 21500, currency: .idr) == mangled.money)

    let signedOutflow = ReceiptTextParser.parse(lines(["Payment Details", "-Rp21.500"]))
    #expect(try Money(amount: 21500, currency: .idr) == signedOutflow.money)
    #expect(!signedOutflow.isLowConfidence)

    let refunded = ReceiptTextParser.parse(lines(["Total -66.400", "Rp 21.500"]))
    #expect(try Money(amount: 21500, currency: .idr) == refunded.money)

    let noise = ReceiptTextParser.parse(lines(["10.23", "11.3 km", "01 Nov 2026 • 08:34", "Rp 66.000"]))
    #expect(try Money(amount: 66000, currency: .idr) == noise.money)
}

@Test
func flagsLowConfidenceParsing() throws {
    let noAmount = ReceiptTextParser.parse(lines(["Pembayaran Berhasil", "Kode Transaksi"]))
    #expect(noAmount.money == nil)
    #expect(noAmount.isLowConfidence)

    let weakOCR = ReceiptTextParser.parse([RecognizedLine(text: "Rp 45.000", confidence: 0.4)])
    #expect(try Money(amount: 45000, currency: .idr) == weakOCR.money)
    #expect(weakOCR.isLowConfidence)

    let conflictingTotals = ReceiptTextParser.parse(lines(["Total Rp 45.000", "Total Rp 45.500"]))
    #expect(try Money(amount: 45500, currency: .idr) == conflictingTotals.money)
    #expect(conflictingTotals.isLowConfidence)
}

@Test
func extractsMerchantNames() throws {
    let labeledSameLine = ReceiptTextParser.parse(lines(["Merchant: Kopi Kenangan", "Total Rp 45.000"]))
    #expect(labeledSameLine.merchantName == "Kopi Kenangan")

    let labeledNextLine = ReceiptTextParser.parse(lines(["Pay To", "ShopeeFood", "21.500"]))
    #expect(labeledNextLine.merchantName == "ShopeeFood")

    let ovoStyle = ReceiptTextParser.parse(lines([
        "Pembayaran Berhasil",
        "JCO DONUTS n COFFEE SA JO",
        "Total Transaksi",
        "Rp66.000",
    ])
    )
    #expect(ovoStyle.merchantName == "JCO DONUTS n COFFEE SA JO")
    #expect(try Money(amount: 66000, currency: .idr) == ovoStyle.money)
    #expect(!ovoStyle.isLowConfidence)

    let firstContentLine = ReceiptTextParser.parse(lines(["16.15", "Back", "m-Transfer", "Send", "Rp 92.200,00"]))
    #expect(firstContentLine.merchantName == "m-Transfer")

    let transferStyle = ReceiptTextParser.parse(
        lines([
            "Transfer Successful",
            "IDR 10,000.00",
            "Beneficiary Name",
            "Beneficiary Account",
            "Transfer to BCA Account",
        ])
    )
    #expect(transferStyle.merchantName == "Transfer to BCA Account")
    #expect(try Money(amount: 10000, currency: .idr) == transferStyle.money)

    let international = ReceiptTextParser.parse(lines(["You sent", "€2.65", "To: Blue Bottle Coffee"]))
    #expect(international.merchantName == "Blue Bottle Coffee")
    #expect(try Money(amount: #require(Decimal(string: "2.65")), currency: .eur) == international.money)

    let backTapBanner = ReceiptTextParser.parse(
        lines([
            "Back Tap",
            "Double Tap Detected",
            "Triple Tap Detected",
            "Double Tap",
            "Ketuk Bagian Belakang",
            "Ketukan Ganda Terdeteksi",
            "Date: 28 Jul 2026",
            "m-Transfer:",
            "Rp 41.700,00",
        ])
    )
    #expect(backTapBanner.merchantName == "m-Transfer")

    let doubleTapMerchant = ReceiptTextParser.parse(lines(["Double Tap Coffee", "Rp 45.000"]))
    #expect(doubleTapMerchant.merchantName == "Double Tap Coffee")

    let noMerchant = ReceiptTextParser.parse(lines(["Transfer Successful", "IDR 10,000.00", "View Details"]))
    #expect(noMerchant.merchantName == nil)
}
