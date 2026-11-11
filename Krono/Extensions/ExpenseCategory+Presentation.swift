//
//  ExpenseCategory+Presentation.swift
//  Krono
//

import CoreDomain
import SwiftUI

extension ExpenseCategory {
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
