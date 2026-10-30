@testable import CoreCurrencyEngine
import CoreDomain
import Foundation
import Testing
import TestSupport

private func decimal(_ string: String) throws -> Decimal {
    try #require(Decimal(string: string))
}

private func makeClient(status: Int = 200, body: String) -> FrankfurterAPIClient {
    let transport = RequestRecorder().transport(status: status, body: Data(body.utf8))
    return FrankfurterAPIClient(httpClient: HTTPClient(transport: transport))
}

struct FrankfurterAPIClientTests {
    @Test
    func fetchesEndpointAndMapsToAppCurrenciesWithExactPrecision() async throws {
        let body = #"""
        {"amount":1.0,"base":"IDR","date":"2026-10-28","rates":{"EUR":0.0000588,"JPY":0.00965,"SGD":0.0000867,"SEK":0.000652}}
        """#
        let recorder = RequestRecorder()
        let client = FrankfurterAPIClient(
            httpClient: HTTPClient(transport: recorder.transport(body: Data(body.utf8)))
        )

        let rates = try await client.fetchRates()
        try #expect(rates == [
            .idr: 1,
            .eur: decimal("0.0000588"),
            .jpy: decimal("0.00965"),
            .sgd: decimal("0.0000867"),
            .sek: decimal("0.000652"),
        ])

        let requests = await recorder.requests
        #expect(requests.first?.url?.path == "/v1/latest")
        #expect(requests.first?.url?.query == "base=IDR&symbols=EUR,JPY,SGD,SEK")
    }

    @Test
    func propagatesServerErrors() async {
        let client = makeClient(status: 500, body: #"{"message":"Service temporarily unavailable"}"#)
        await #expect(throws: HTTPClientError.server(statusCode: 500)) {
            try await client.fetchRates()
        }
    }

    @Test
    func rejectsUnexpectedBaseAndMalformedBody() async {
        let wrongBase = makeClient(body: #"{"base":"USD","date":"2026-10-28","rates":{}}"#)
        await #expect(throws: CurrencyRateError.unexpectedBase("USD")) {
            try await wrongBase.fetchRates()
        }

        let malformed = makeClient(body: "not json")
        await #expect(throws: HTTPClientError.decoding) {
            try await malformed.fetchRates()
        }
    }
}
