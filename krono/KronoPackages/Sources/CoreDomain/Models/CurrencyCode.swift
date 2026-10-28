public enum CurrencyCode: String, CaseIterable, Codable, Sendable {
    case jpy = "JPY"
    case idr = "IDR"
    case eur = "EUR"
    case sgd = "SGD"
    case sek = "SEK"

    /// IDR is 0 by design: rupiah is used in whole units in practice, even though ISO 4217 lists 2.
    public var minorUnitDigits: Int {
        switch self {
        case .jpy, .idr: 0
        case .eur, .sgd, .sek: 2
        }
    }

    public var symbol: String {
        switch self {
        case .jpy: "¥"
        case .idr: "Rp"
        case .eur: "€"
        case .sgd: "S$"
        case .sek: "kr"
        }
    }
}
