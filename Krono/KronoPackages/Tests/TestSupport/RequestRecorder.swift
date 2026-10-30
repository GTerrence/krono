import Foundation

/// Records every request sent through its transports and answers with a canned response.
public actor RequestRecorder {
    public private(set) var requests: [URLRequest] = []

    public init() { }

    public nonisolated func transport(
        status: Int = 200,
        body: Data = Data(),
        error: Error? = nil
    ) -> @Sendable (URLRequest) async throws -> (Data, URLResponse) {
        { [self] request in
            await record(request)
            if let error {
                throw error
            }
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            return (body, response)
        }
    }

    private func record(_ request: URLRequest) {
        requests.append(request)
    }
}
