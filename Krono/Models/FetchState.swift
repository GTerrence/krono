//
//  FetchState.swift
//  Krono
//

import Foundation

protocol RedactedPlaceholderProviding {
    static var placeholder: Self { get }
}

extension Array: RedactedPlaceholderProviding where Element: RedactedPlaceholderProviding {
    static var placeholder: [Element] {
        [Element.placeholder]
    }
}

protocol EmptyCheckable {
    var isEmpty: Bool { get }
}

extension Array: EmptyCheckable { }

struct ErrorStateContent: Identifiable, Equatable, Hashable, Sendable {
    let symbolName: String
    let title: String
    let description: String

    var id: String {
        "\(symbolName)|\(title)|\(description)"
    }

    init(
        symbolName: String = "exclamationmark.triangle.fill",
        title: String,
        description: String
    ) {
        self.symbolName = symbolName
        self.title = title
        self.description = description
    }
}

enum FetchState<T> {
    case idle
    case loading
    case loaded(T)
    case error(ErrorStateContent, T?)

    var value: T? {
        switch self {
        case .idle, .loading:
            nil
        case let .loaded(data):
            data
        case let .error(_, previousData):
            previousData
        }
    }

    var isLoading: Bool {
        if case .loading = self {
            return true
        }
        return false
    }

    func map<U>(_ transform: (T) -> U) -> FetchState<U> {
        switch self {
        case .idle:
            .idle
        case .loading:
            .loading
        case let .loaded(data):
            .loaded(transform(data))
        case let .error(error, previousData):
            .error(error, previousData.map(transform))
        }
    }
}

extension FetchState: Equatable where T: Equatable { }

extension FetchState: Sendable where T: Sendable { }
