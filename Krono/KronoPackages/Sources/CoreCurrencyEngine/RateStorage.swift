import Foundation

public protocol RateStorage: Sendable {
    func load() throws -> RateSnapshot?
    func save(_ snapshot: RateSnapshot) throws
}

/// JSON cache on disk. Point it at an App Group URL so the app, AppIntents, and widget share one copy.
public struct FileRateStorage: RateStorage {
    private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    /// Returns `nil` when nothing has been written yet. Corrupt data throws so the caller can refetch.
    public func load() throws -> RateSnapshot? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(RateSnapshot.self, from: Data(contentsOf: fileURL))
    }

    /// Creates the containing directory when needed and replaces the file atomically.
    public func save(_ snapshot: RateSnapshot) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try encoder.encode(snapshot).write(to: fileURL, options: .atomic)
    }
}
