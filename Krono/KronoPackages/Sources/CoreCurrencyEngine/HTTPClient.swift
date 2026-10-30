import Foundation

public typealias HTTPTransport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

public enum HTTPClientError: Error, Equatable, LocalizedError {
    case invalidRequest(url: String)
    case transport(URLError)
    case unexpectedResponse
    case server(statusCode: Int)
    case decoding

    public var errorDescription: String? {
        switch self {
        case .invalidRequest:
            "The request could not be created."
        case let .transport(error):
            error.localizedDescription
        case .unexpectedResponse:
            "The server returned an unexpected response."
        case let .server(statusCode):
            Self.message(for: statusCode)
        case .decoding:
            "The server sent data the app could not read."
        }
    }

    private static func message(for statusCode: Int) -> String {
        switch statusCode {
        case 401, 403: "Authorization Required"
        case 404: "Those rates aren't available."
        case 429: "Too many requests. Try again shortly."
        case 500 ... 599: "Something went wrong. Please try again."
        default: "The request failed."
        }
    }
}

public struct HTTPClient: @unchecked Sendable {
    private let transport: HTTPTransport
    private let decoder: JSONDecoder

    public init(
        transport: @escaping HTTPTransport = { try await URLSession.shared.data(for: $0) },
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.transport = transport
        self.decoder = decoder
    }

    /// Sends the request and returns the raw body for 2xx responses.
    public func send(_ request: HTTPRequest) async throws -> Data {
        try Task.checkCancellation()

        var urlRequest = URLRequest(url: request.url)
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.httpBody = request.body
        request.headers.forEach { urlRequest.setValue($1, forHTTPHeaderField: $0) }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await transport(urlRequest)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as URLError {
            throw HTTPClientError.transport(error)
        }
        try Task.checkCancellation()

        guard let httpResponse = response as? HTTPURLResponse else {
            throw HTTPClientError.unexpectedResponse
        }
        guard (200 ..< 300).contains(httpResponse.statusCode) else {
            throw HTTPClientError.server(statusCode: httpResponse.statusCode)
        }
        return data
    }

    /// Sends the request and decodes the body into `T` with the injected decoder.
    public func send<T: Decodable>(_ request: HTTPRequest, as type: T.Type) async throws -> T {
        let data = try await send(request)
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw HTTPClientError.decoding
        }
    }
}
