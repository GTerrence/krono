import Foundation
import SwiftData

public enum PersistenceStore {
    public static let appGroupIdentifier = "group.id.terrencepramono.krono"

    public static func makeContainer() throws -> ModelContainer {
        guard let directory = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier)
        else {
            throw PersistenceStoreError.appGroupUnavailable
        }
        let configuration = ModelConfiguration(url: directory.appending(path: "Krono.store"))
        return try ModelContainer(for: TransactionEntity.self, configurations: configuration)
    }
}

public enum PersistenceStoreError: LocalizedError {
    case appGroupUnavailable

    public var errorDescription: String? {
        "Krono's shared storage is unavailable. Build with signing enabled."
    }
}
