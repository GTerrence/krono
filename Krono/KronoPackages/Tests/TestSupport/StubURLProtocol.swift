import Foundation

/// Per-session request stub. Each session registers its own handler under a unique scheme token,
/// so parallel test suites never share stub state. The token is stripped before the handler runs,
/// so handlers and assertions see the URL the caller meant to request.
public final class StubURLProtocol: URLProtocol {
    public typealias Handler = @Sendable (URLRequest) throws -> (HTTPURLResponse, Data)

    private nonisolated(unsafe) static var handlers: [String: Handler] = [:]
    private static let prefix = "stub"

    override public class func canInit(with request: URLRequest) -> Bool {
        request.url?.scheme?.hasPrefix("\(prefix)-") == true
    }

    override public class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override public func startLoading() {
        guard let url = request.url,
              let token = url.scheme.flatMap({ $0.split(separator: "-", maxSplits: 1).last.map(String.init) }),
              let handler = Self.handlers[token]
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        components.scheme = "https"
        var cleanRequest = request
        cleanRequest.url = components.url

        do {
            let (response, data) = try handler(cleanRequest)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override public func stopLoading() { }

    /// Returns a session whose requests are answered by `handler`, plus the scheme-tagged origin
    /// that caller-supplied URLs must be rewritten to.
    public static func makeSession(handler: @escaping Handler) -> (session: URLSession, scheme: String) {
        let token = UUID().uuidString
        handlers[token] = handler
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return (URLSession(configuration: configuration), token)
    }

    /// Rewrites `https://host/path` to `stub-uuid://host/path` for a session from `makeSession`.
    public static func tagged(_ url: URL, with scheme: String) -> URL {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        components.scheme = "\(prefix)-\(scheme)"
        return components.url!
    }
}
