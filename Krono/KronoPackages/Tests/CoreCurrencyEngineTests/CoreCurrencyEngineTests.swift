@testable import CoreCurrencyEngine
import CoreDomain
import Foundation
import Testing

private func decimal(_ string: String) throws -> Decimal {
    try #require(Decimal(string: string))
}

private func makeClient() -> FrankfurterAPIClient {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [MockURLProtocol.self]
    return FrankfurterAPIClient(session: URLSession(configuration: configuration))
}

private func stub(status: Int = 200, body: String) {
    MockURLProtocol.handler = { request in
        (HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, Data(body.utf8))
    }
}

@Suite(.serialized)
struct FrankfurterAPIClientTests {
    @Test
    func fetchesEndpointAndMapsToAppCurrenciesWithExactPrecision() async throws {
        let body = #"""
        {"amount":1.0,"base":"IDR","date":"2026-10-28","rates":{"EUR":0.0000588,"JPY":0.00965,"SGD":0.0000867,"SEK":0.000652}}
        """#
        MockURLProtocol.handler = { request in
            #expect(request.url == FrankfurterAPIClient.endpoint)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(body.utf8))
        }

        let rates = try await makeClient().fetchRates()
        try #expect(rates == [
            .idr: 1,
            .eur: decimal("0.0000588"),
            .jpy: decimal("0.00965"),
            .sgd: decimal("0.0000867"),
            .sek: decimal("0.000652"),
        ])
    }

    @Test(arguments: [
        (500, "{}", CurrencyRateError.httpStatus(500)),
        (200, #"{"base":"USD","date":"2026-10-28","rates":{}}"#, CurrencyRateError.unexpectedBase("USD")),
    ])
    func throwsOnBadStatusOrBase(status: Int, body: String, expected: CurrencyRateError) async {
        stub(status: status, body: body)
        await #expect(throws: expected) {
            try await makeClient().fetchRates()
        }
    }

    @Test
    func throwsDecodingErrorOnMalformedBody() async {
        stub(body: "not json")
        await #expect(throws: DecodingError.self) {
            try await makeClient().fetchRates()
        }
    }
}
