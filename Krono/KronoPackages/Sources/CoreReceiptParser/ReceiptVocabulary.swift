import CoreDomain
import Foundation

/// Shared normalization rules and word lists for the receipt OCR heuristics.
///
/// Kept in one place so the amount extractor, merchant extractor, and category classifier
/// always agree on what counts as chrome, a label, or a keyword.
enum ReceiptVocabulary {
    /// Words that mark a line — or the line directly above it — as carrying the receipt total.
    static let totalKeywords: Set = [
        "total", "tagihan", "jumlah", "bayar", "dibayar", "paid", "payment", "amount",
    ]

    /// Tokens of labels whose line, or the line below it, names the merchant.
    static let strongMerchantLabels: Set = [
        "merchant", "name", "pay", "to", "ke", "kepada", "restaurant", "location",
        "store", "toko", "payee", "beneficiary", "penerima",
    ]

    /// Tokens of purely structural lines (labels and table headers) that never name a merchant.
    static let labelTokens: Set = [
        "merchant", "name", "pay", "to", "ke", "kepada", "restaurant", "location",
        "store", "toko", "payee", "beneficiary", "penerima",
        "account", "rekening", "transaction", "transaksi", "type", "method", "details",
        "detail", "sn", "kode", "waktu", "acquirer", "issuer", "dari", "balance",
        "cash", "price", "fee", "delivery", "handling", "discounts", "discount",
        "item", "items", "purchase", "order", "time", "date", "number", "no", "ref",
        "summary", "aktivitas",
    ]

    /// Tokens of UI chrome (buttons, statuses, footnotes) that pollute OCR output.
    /// A line containing any of these is never a merchant and never a classification hint.
    static let chromeTokens: Set = [
        "back", "ok", "send", "tutup", "copy", "view", "download", "repeat",
        "subscribe", "help", "delivered", "successful", "berhasil", "completed",
        "split", "plus", "need", "services",
    ]

    /// Tier-2 merchant/receipt keywords mapped to their category (Tier 1 memory and Tier 3
    /// embeddings never consult this table; it is the deterministic middle tier).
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

    /// Case- and diacritic-insensitive word tokens, split on anything non-alphanumeric.
    /// "ShopeeFood" stays one token so compound brand keywords can match it.
    static func tokens(in text: String) -> [String] {
        text.folding(options: .diacriticInsensitive, locale: nil)
            .lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// Canonical Tier-1 memory key: lowercased, diacritic-folded, whitespace collapsed.
    static func normalizedMerchant(_ name: String) -> String {
        name.folding(options: .diacriticInsensitive, locale: nil)
            .lowercased()
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// True when any token is UI chrome; such lines are skipped by every tier.
    static func isChromeLine(_ text: String) -> Bool {
        let lineTokens = tokens(in: text)
        return !lineTokens.isEmpty && lineTokens.contains { chromeTokens.contains($0) }
    }

    /// True when every token is a structural label, e.g. "Payment Details" or "Ke Rekening".
    static func isLabelLine(_ text: String) -> Bool {
        let lineTokens = tokens(in: text)
        return !lineTokens.isEmpty && lineTokens.allSatisfy { labelTokens.contains($0) }
    }
}
