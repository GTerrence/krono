import Foundation

public enum HTTPClientError: Error, Equatable, LocalizedError {
    case invalidRequest(url: String)
    case transport(URLError)
    case unexpectedResponse
    case server(statusCode: Int, message: String?)
    case decoding

    public var errorDescription: String? {
        switch self {
        case let .invalidRequest(url):
            "That request could not be built (\(url))."
        case let .transport(error):
            error.localizedDescription
        case .unexpectedResponse:
            "The server returned an unexpected response."
        case let .server(statusCode, message):
            message ?? Self.defaultMessage(for: statusCode)
        case .decoding:
            "The server sent data the app could not read."
        }
    }

    private static func defaultMessage(for statusCode: Int) -> String {
        switch statusCode {
        case 401, 403: "You are not allowed to do that (HTTP \(statusCode))."
        case 404: "Not found (HTTP \(statusCode))."
        case 429: "Too many requests. Try again shortly (HTTP \(statusCode))."
        case 500 ... 599: "Something went wrong on the server (HTTP \(statusCode))."
        default: "The request failed (HTTP \(statusCode))."
        }
    }
}

public struct HTTPClient: @unchecked Sendable {
    private struct ErrorEnvelope: Decodable {
        let message: String?
        let error: String?
    }

    private let session: URLSession
    private let decoder: JSONDecoder

    /// The decoder is injected once and must not be mutated afterwards. Each decode builds its own
    /// internal implementation, so sharing it across concurrent requests is safe.
    public init(session: URLSession = .shared, decoder: JSONDecoder = JSONDecoder()) {
        self.session = session
        self.decoder = decoder
    }

    /// Keeps cancellation as cancellation so callers can tell a cancelled request from a real
    /// network failure. `URLSession` reports cancellation as `URLError.cancelled`.
    static func mappingTransportError(_ error: Error) -> Error {
        if error is CancellationError {
            return CancellationError()
        }
        guard let urlError = error as? URLError else {
            return HTTPClientError.transport(URLError(.unknown))
        }
        return urlError.code == .cancelled ? CancellationError() : HTTPClientError.transport(urlError)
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
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            throw Self.mappingTransportError(error)
        }
        try Task.checkCancellation()

        guard let httpResponse = response as? HTTPURLResponse else {
            throw HTTPClientError.unexpectedResponse
        }
        guard (200 ..< 300).contains(httpResponse.statusCode) else {
            throw HTTPClientError.server(
                statusCode: httpResponse.statusCode,
                message: errorMessage(from: data)
            )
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

    private func errorMessage(from data: Data) -> String? {
        if let envelope = try? decoder.decode(
            ErrorEnvelope.self,
            from: data
        ) {
            if let message = envelope.message, !message.isEmpty {
                return message
            }
            if let error = envelope.error, !error.isEmpty {
                return error
            }
        }
        if let text = String(data: data, encoding: .utf8) {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty, !trimmed.hasPrefix("<") {
                return trimmed
            }
        }
        return nil
    }
}
