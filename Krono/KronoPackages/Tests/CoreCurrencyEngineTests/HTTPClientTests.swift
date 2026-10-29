@testable import CoreCurrencyEngine
import Foundation
import Testing
import TestSupport

private let sampleURL = URL(string: "https://example.com/v1/thing")!

/// Builds a client and the URL to send through it, backed by a private stub session, so no test
/// ever reaches the real network or shares stub state with a parallel suite.
private func makeClient(
    _ handler: @escaping StubURLProtocol.Handler
) -> (client: HTTPClient, url: URL, baseURL: URL) {
    let (session, scheme) = StubURLProtocol.makeSession(handler: handler)
    let base = URL(string: "https://example.com")!
    return (
        HTTPClient(session: session),
        StubURLProtocol.tagged(sampleURL, with: scheme),
        StubURLProtocol.tagged(base, with: scheme)
    )
}

private func capturedError(_ operation: () async throws -> Data) async -> Error? {
    do {
        _ = try await operation()
        Issue.record("Expected an error to be thrown")
        return nil
    } catch {
        return error
    }
}

struct HTTPClientTests {
    private struct Payload: Decodable {
        let value: Int
    }

    private struct SnakePayload: Decodable {
        let itemCount: Int
    }

    @Test
    func returnsBodyAndSendsMethodHeadersAndQuery() async throws {
        let body = #"{"value":42}"#
        let (client, _, baseURL) = makeClient { request in
            #expect(request.httpMethod == "GET")
            #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
            #expect(request.url?.scheme == "https")
            #expect(request.url?.query == "q=a%20b&page=2")
            return (
                HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data(body.utf8)
            )
        }

        let request = try HTTPRequest(
            baseURL: baseURL,
            path: "/v1/search",
            queryItems: [URLQueryItem(name: "q", value: "a b"), URLQueryItem(name: "page", value: "2")],
            headers: ["Accept": "application/json"]
        )
        let decoded = try await client.send(request, as: Payload.self)
        #expect(decoded.value == 42)
    }

    @Test(arguments: [
        (500, #"{"message":"Rate base is not supported"}"#, "Rate base is not supported"),
        (400, #"{"error":"bad symbols"}"#, "bad symbols"),
        (503, "<html>oops</html>", "Something went wrong on the server (HTTP 503)."),
        (404, "", "Not found (HTTP 404)."),
        (403, "", "You are not allowed to do that (HTTP 403)."),
    ])
    func serverErrorsPreferBodyMessageThenFallBack(status: Int, body: String, expected: String) async {
        let (client, url, _) = makeClient { request in
            (
                HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!,
                Data(body.utf8)
            )
        }
        let error = await capturedError { try await client.send(HTTPRequest(url)) }
        #expect((error as? HTTPClientError)?.errorDescription == expected)
    }

    @Test
    func isolatesTransportAndDecodingFailures() async {
        let (failingClient, url, _) = makeClient { _ in throw URLError(.notConnectedToInternet) }
        let transportError = await capturedError { try await failingClient.send(HTTPRequest(url)) }
        if case let .transport(urlError)? = transportError as? HTTPClientError {
            #expect(urlError.code == .notConnectedToInternet)
        } else {
            Issue.record("Expected a transport error, got \(String(describing: transportError))")
        }

        let (brokenClient, brokenURL, _) = makeClient { request in
            (
                HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data("not json".utf8)
            )
        }
        await #expect(throws: HTTPClientError.decoding) {
            try await brokenClient.send(HTTPRequest(brokenURL), as: Payload.self)
        }
    }

    @Test
    func keepsCancellationDistinctFromNetworkFailures() {
        #expect(HTTPClient.mappingTransportError(CancellationError()) is CancellationError)
        #expect(HTTPClient.mappingTransportError(URLError(.cancelled)) is CancellationError)
        #expect(HTTPClient.mappingTransportError(URLError(.timedOut)) is HTTPClientError)
    }

    @Test
    func usesInjectedDecoder() async throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let (session, scheme) = StubURLProtocol.makeSession { request in
            (
                HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data(#"{"item_count":3}"#.utf8)
            )
        }

        let client = HTTPClient(session: session, decoder: decoder)
        let payload = try await client.send(
            HTTPRequest(StubURLProtocol.tagged(sampleURL, with: scheme)),
            as: SnakePayload.self
        )
        #expect(payload.itemCount == 3)
    }
}
