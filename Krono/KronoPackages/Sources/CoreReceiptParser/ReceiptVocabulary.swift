import CoreDomain
import Foundation

public enum ReceiptVocabulary {
    /// Words marking a line, or the line directly above it, as the receipt total.
    static let totalKeywords: Set = [
        "total", "tagihan", "jumlah", "bayar", "dibayar", "paid", "payment", "amount",
    ]

    /// Labels whose line, or the line below it, names the merchant.
    static let strongMerchantLabels: Set = [
        "merchant", "name", "pay", "to", "ke", "kepada", "restaurant", "location",
        "store", "toko", "payee", "beneficiary", "penerima",
    ]

    /// Structural lines (labels and table headers) that never name a merchant.
    static let labelTokens: Set = [
        "merchant", "name", "pay", "to", "ke", "kepada", "restaurant", "location",
        "store", "toko", "payee", "beneficiary", "penerima",
        "account", "rekening", "transaction", "transaksi", "type", "method", "details",
        "detail", "sn", "kode", "waktu", "acquirer", "issuer", "dari", "balance",
        "cash", "price", "fee", "delivery", "handling", "discounts", "discount",
        "item", "items", "purchase", "order", "time", "date", "number", "no", "ref",
        "summary", "aktivitas",
    ]

    /// Text from the app's own interface rather than the receipt: buttons, status banners,
    /// footnotes. Never a merchant and never a category hint.
    static let chromeTokens: Set = [
        "back", "ok", "send", "tutup", "copy", "view", "download", "repeat",
        "subscribe", "help", "delivered", "successful", "berhasil", "completed",
        "split", "plus", "need", "services", "detected", "terdeteksi",
    ]

    /// Full-line system banner phrases whose individual words may appear in real merchant names.
    static let chromePhrases: Set = [
        "double tap", "triple tap", "ketuk bagian belakang",
    ]

    static let categoryKeywords: [String: ExpenseCategory] = [
        "gofood": .foodAndDrink,
        "shopeefood": .foodAndDrink,
        "food": .foodAndDrink,
        "kopi": .foodAndDrink,
        "coffee": .foodAndDrink,
        "kenangan": .foodAndDrink,
        "restaurant": .foodAndDrink,
        "restoran": .foodAndDrink,
        "resto": .foodAndDrink,
        "cafe": .foodAndDrink,
        "warung": .foodAndDrink,
        "makan": .foodAndDrink,
        "goride": .transport,
        "grab": .transport,
        "mrt": .transport,
        "lrt": .transport,
        "krl": .transport,
        "parkir": .transport,
        "parking": .transport,
        "tol": .transport,
        "toll": .transport,
        "taxi": .transport,
        "taksi": .transport,
        "transit": .transport,
        "indomaret": .shopping,
        "alfamart": .shopping,
        "tokopedia": .shopping,
        "shopee": .shopping,
        "shopeepay": .shopping,
        "lazada": .shopping,
        "minimart": .shopping,
        "toko": .shopping,
        "retail": .shopping,
        "pln": .bills,
        "listrik": .bills,
        "pulsa": .bills,
        "token": .bills,
        "internet": .bills,
        "wifi": .bills,
        "telkom": .bills,
        "indihome": .bills,
        "pdam": .bills,
        "bpjs": .bills,
        "bill": .bills,
        "invoice": .bills,
        "utility": .bills,
    ]

    public static func normalizedMerchant(_ name: String) -> String {
        name.folding(options: .diacriticInsensitive, locale: nil)
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// "ShopeeFood" stays one token so compound brand keywords can match it.
    static func tokens(in text: String) -> [String] {
        text.folding(options: .diacriticInsensitive, locale: nil)
            .lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    static func isChromeLine(_ text: String) -> Bool {
        let lineTokens = tokens(in: text)
        guard !lineTokens.isEmpty else { return false }
        return lineTokens.contains { chromeTokens.contains($0) }
            || chromePhrases.contains(lineTokens.joined(separator: " "))
    }

    static func isLabelLine(_ text: String) -> Bool {
        let candidate = text.contains(":")
            ? text.split(separator: ":", maxSplits: 1).first.map(String.init) ?? ""
            : text
        let lineTokens = tokens(in: candidate)
        return !lineTokens.isEmpty && lineTokens.allSatisfy { labelTokens.contains($0) }
    }
}
