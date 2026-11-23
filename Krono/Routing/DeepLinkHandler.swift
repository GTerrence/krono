//
//  DeepLinkHandler.swift
//  Krono
//

import CoreDomain
import Foundation
import Observation

enum AppRoute: Equatable {
    case editExpenseDraft(CoreDomain.Transaction)
}

@Observable
@MainActor
final class DeepLinkHandler {
    static let shared = DeepLinkHandler()

    private(set) var pendingRoute: AppRoute?

    init() { }

    func open(_ route: AppRoute) {
        pendingRoute = route
    }

    func handle(_ url: URL) {
        guard url.scheme?.lowercased() == "krono",
              url.host?.lowercased() == "edit-draft",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else {
            return
        }

        let query = Dictionary(
            (components.queryItems ?? []).compactMap { item in
                item.value.map { (item.name, $0) }
            },
            uniquingKeysWith: { _, latest in latest }
        )

        guard let draft = try? ExpenseDraftFactory.makeTransaction(
            merchant: query["merchant"] ?? "",
            amountString: query["amount"] ?? "0",
            currencyCode: query["currency"] ?? CurrencyCode.idr.rawValue,
            categoryRawValue: query["category"] ?? ExpenseCategory.others.rawValue,
            isVerified: false
        ) else {
            return
        }

        open(.editExpenseDraft(draft))
    }

    func consumeRoute() -> AppRoute? {
        let route = pendingRoute
        pendingRoute = nil
        return route
    }
}
