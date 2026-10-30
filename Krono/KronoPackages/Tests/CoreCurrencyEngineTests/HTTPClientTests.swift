@testable import CoreCurrencyEngine
import Foundation
import Testing
import TestSupport

private let sampleURL = URL(string: "https://example.com/v1/thing")!

struct HTTPClientTests {
    private struct Payload: Decodable {
        let value: Int
    }

    private struct SnakePayload: Decodable {
        let itemCount: Int
    }

    @Test
    func sendsRequestAndDecodesBody() async throws {
        let recorder = RequestRecorder()
        let client = HTTPClient(transport: recorder.transport(body: Data(#"{"value":42}"#.utf8)))
        let baseURL = try #require(URL(string: "https://example.com"))
        let request = try HTTPRequest(
            baseURL: baseURL,
            path: "/v1/search",
            queryItems: [URLQueryItem(name: "q", value: "a b"), URLQueryItem(name: "page", value: "2")],
            headers: ["Accept": "application/json"]
        )

        let decoded = try await client.send(request, as: Payload.self)
        #expect(decoded.value == 42)

        let requests = await recorder.requests
        let sent = try #require(requests.first)
        #expect(sent.httpMethod == "GET")
        #expect(sent.value(forHTTPHeaderField: "Accept") == "application/json")
        #expect(sent.url?.absoluteString == "https://example.com/v1/search?q=a%20b&page=2")
    }

    @Test(arguments: [
        (400, "The request failed."),
        (403, "Authorization Required"),
        (404, "Those rates aren't available."),
        (429, "Too many requests. Try again shortly."),
        (503, "Something went wrong. Please try again."),
    ])
    func mapsStatusCodesToUserMessagesWithoutServerBody(status: Int, expected: String) async {
        let body = Data(#"{"message":"Rate base is not supported"}"#.utf8)
        let client = HTTPClient(transport: RequestRecorder().transport(status: status, body: body))
        let error = await capturedError { try await client.send(HTTPRequest(sampleURL)) }
        #expect((error as? HTTPClientError)?.errorDescription == expected)
    }

    @Test
    func separatesCancellationTransportAndDecodingFailures() async {
        let cancelled = HTTPClient(transport: RequestRecorder().transport(error: URLError(.cancelled)))
        await #expect(throws: CancellationError.self) {
            try await cancelled.send(HTTPRequest(sampleURL))
        }

        let failing = HTTPClient(transport: RequestRecorder().transport(error: URLError(.notConnectedToInternet)))
        await #expect(throws: HTTPClientError.transport(URLError(.notConnectedToInternet))) {
            try await failing.send(HTTPRequest(sampleURL))
        }

        let broken = HTTPClient(transport: RequestRecorder().transport(body: Data("not json".utf8)))
        await #expect(throws: HTTPClientError.decoding) {
            try await broken.send(HTTPRequest(sampleURL), as: Payload.self)
        }
    }

    @Test
    func usesInjectedDecoder() async throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let client = HTTPClient(
            transport: RequestRecorder().transport(body: Data(#"{"item_count":3}"#.utf8)),
            decoder: decoder
        )
        let payload = try await client.send(HTTPRequest(sampleURL), as: SnakePayload.self)
        #expect(payload.itemCount == 3)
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
}
