public enum ExpenseCategory: String, CaseIterable, Codable, Sendable {
    case foodAndDrink
    case transport
    case shopping
    case bills
    case others

    public var displayName: String {
        switch self {
        case .foodAndDrink: "Food & Drink"
        case .transport: "Transport"
        case .shopping: "Shopping"
        case .bills: "Bills"
        case .others: "Others"
        }
    }
}
