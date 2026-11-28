//
//  ExpenseCategory+Presentation.swift
//  Krono
//

import CoreDomain
import SwiftUI

extension ExpenseCategory {
    nonisolated var symbolName: String {
        switch self {
        case .foodAndDrink: "fork.knife"
        case .transport: "car.fill"
        case .shopping: "bag.fill"
        case .bills: "doc.text.fill"
        case .others: "square.grid.2x2.fill"
        }
    }

    var tint: Color {
        switch self {
        case .foodAndDrink: .orange
        case .transport: .red
        case .shopping: .green
        case .bills: .blue
        case .others: .gray
        }
    }
}
