import CoreCurrencyEngine
import CorePersistence
import Foundation

enum SharedRateStorage {
    nonisolated static func fileURL(fileManager: FileManager = .default) -> URL {
        let directory = fileManager
            .containerURL(forSecurityApplicationGroupIdentifier: PersistenceStore.appGroupIdentifier)
            ?? fileManager.temporaryDirectory
        return directory.appending(path: KronoWidgetConstants.exchangeRatesFileName)
    }

    nonisolated static func makeDefault() -> FileRateStorage {
        FileRateStorage(fileURL: fileURL())
    }
}
