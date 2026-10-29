import Foundation

public enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

public struct HTTPRequest: Sendable {
    public var url: URL
    public var method: HTTPMethod
    public var headers: [String: String]
    public var body: Data?

    public init(_ url: URL, method: HTTPMethod = .get, headers: [String: String] = [:], body: Data? = nil) {
        self.url = url
        self.method = method
        self.headers = headers
        self.body = body
    }

    /// Builds a request from a path plus query items, e.g. `/v1/latest` with `base=IDR`.
    public init(
        baseURL: URL,
        path: String,
        queryItems: [URLQueryItem] = [],
        method: HTTPMethod = .get,
        headers: [String: String] = [:],
        body: Data? = nil
    ) throws {
        let trimmedPath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        let combined = baseURL.appendingPathComponent(trimmedPath)
        guard var components = URLComponents(url: combined, resolvingAgainstBaseURL: false) else {
            throw HTTPClientError.invalidRequest(url: combined.absoluteString)
        }
        components.queryItems = queryItems.isEmpty ? nil : queryItems
        guard let url = components.url else {
            throw HTTPClientError.invalidRequest(url: combined.absoluteString)
        }
        self.init(url, method: method, headers: headers, body: body)
    }
}
