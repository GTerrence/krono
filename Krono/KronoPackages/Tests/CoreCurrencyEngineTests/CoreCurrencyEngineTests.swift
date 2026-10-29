@testable import CoreCurrencyEngine
import CoreDomain
import CoreNetworking
import Foundation
import Testing
import TestSupport

private let baseURL = URL(string: "https://api.frankfurter.dev")!

private func decimal(_ string: String) throws -> Decimal {
    try #require(Decimal(string: string))
}

/// Builds a client whose session answers with `handler`, plus the base URL tagged for that session.
private func makeClient(
    _ handler: @escaping StubURLProtocol.Handler
) -> FrankfurterAPIClient {
    let (session, scheme) = StubURLProtocol.makeSession(handler: handler)
    return FrankfurterAPIClient(
        baseURL: StubURLProtocol.tagged(baseURL, with: scheme),
        httpClient: HTTPClient(session: session)
    )
}

private func responder(status: Int = 200, body: String) -> StubURLProtocol.Handler {
    { request in
        (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
    }
}

private func capturedError(_ operation: () async throws -> [CurrencyCode: Decimal]) async -> Error? {
    do {
        _ = try await operation()
        Issue.record("Expected an error to be thrown")
        return nil
    } catch {
        return error
    }
}

struct FrankfurterAPIClientTests {
    @Test
    func fetchesEndpointAndMapsToAppCurrenciesWithExactPrecision() async throws {
        let body = #"""
        {"amount":1.0,"base":"IDR","date":"2026-10-28","rates":{"EUR":0.0000588,"JPY":0.00965,"SGD":0.0000867,"SEK":0.000652}}
        """#
        let client = makeClient { request in
            #expect(request.url?.path == "/v1/latest")
            #expect(request.url?.query == "base=IDR&symbols=EUR,JPY,SGD,SEK")
            return try responder(body: body)(request)
        }

        let rates = try await client.fetchRates()
        try #expect(rates == [
            .idr: 1,
            .eur: decimal("0.0000588"),
            .jpy: decimal("0.00965"),
            .sgd: decimal("0.0000867"),
            .sek: decimal("0.000652"),
        ])
    }

    @Test
    func surfacesServerErrorMessage() async {
        let client = makeClient(responder(status: 500, body: #"{"message":"Service temporarily unavailable"}"#))
        let error = await capturedError { try await client.fetchRates() }
        #expect((error as? HTTPClientError)?.errorDescription == "Service temporarily unavailable")
    }

    @Test
    func rejectsUnexpectedBaseAndMalformedBody() async {
        let wrongBase = makeClient(responder(body: #"{"base":"USD","date":"2026-10-28","rates":{}}"#))
        await #expect(throws: CurrencyRateError.unexpectedBase("USD")) {
            try await wrongBase.fetchRates()
        }

        let malformed = makeClient(responder(body: "not json"))
        await #expect(throws: CurrencyRateError.decoding) {
            try await malformed.fetchRates()
        }
    }
}
