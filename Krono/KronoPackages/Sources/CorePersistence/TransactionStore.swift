import Foundation
import SwiftData

public enum TransactionStore {
    public static let appGroupIdentifier = "group.id.terrencepramono.krono"

    /// Unsigned builds have no App Group container, so they fall back to Application Support.
    public static func makeContainer() throws -> ModelContainer {
        let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let configuration = ModelConfiguration(url: directory.appending(path: "Krono.store"))
        return try ModelContainer(for: TransactionEntity.self, configurations: configuration)
    }
}
