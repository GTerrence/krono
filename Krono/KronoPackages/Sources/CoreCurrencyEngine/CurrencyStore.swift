import CoreDomain
import Foundation

public enum CurrencyStoreError: Error, Equatable, Sendable {
    case unsupportedSourceCurrency(CurrencyCode)
    case missingRate(CurrencyCode)
}

public protocol RateSource: Sendable {
    func fetchRates() async throws -> ExchangeRates
}

public protocol RateStorage: Sendable {
    func load() -> RateSnapshot?
    func save(_ snapshot: RateSnapshot) throws
}

public struct FileRateStorage: RateStorage {
    private let fileURL: URL

    public init(fileURL: URL) {
        self.fileURL = fileURL
    }

    public func load() -> RateSnapshot? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(RateSnapshot.self, from: data)
    }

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

/// Runs in its own process per caller, so the disk file is the only state the app, AppIntents, and widget share.
public actor CurrencyStore {
    public struct Conversion: Equatable, Sendable {
        public let money: Money
        public let publishedOn: String

        public init(money: Money, publishedOn: String) {
            self.money = money
            self.publishedOn = publishedOn
        }
    }

    private let source: any RateSource
    private let storage: any RateStorage
    private let seed: ExchangeRates?
    private let ttl: TimeInterval
    private let now: @Sendable () -> Date

    private var snapshot: RateSnapshot?
    private var inFlight: Task<ExchangeRates, any Error>?

    public init(
        source: any RateSource,
        storage: any RateStorage,
        seed: ExchangeRates? = .bundledSeed,
        ttl: TimeInterval = 24 * 60 * 60,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.source = source
        self.storage = storage
        self.seed = seed
        self.ttl = ttl
        self.now = now
    }

    public func convert(_ money: Money, to target: CurrencyCode) async throws -> Conversion {
        guard money.currency == .idr else {
            throw CurrencyStoreError.unsupportedSourceCurrency(money.currency)
        }

        let rates = try await currentRates()
        guard let rate = rates.rate(for: target) else {
            throw CurrencyStoreError.missingRate(target)
        }

        let converted = try Money(amount: money.amount * rate, currency: target)
        return Conversion(money: converted, publishedOn: rates.publishedOn)
    }

    private func currentRates() async throws -> ExchangeRates {
        if let snapshot, snapshot.isFresh(at: now(), ttl: ttl) {
            return snapshot.rates
        }

        var diskSnapshot: RateSnapshot?
        if inFlight == nil {
            diskSnapshot = storage.load()
            if let diskSnapshot, diskSnapshot.isFresh(at: now(), ttl: ttl) {
                snapshot = diskSnapshot
                return diskSnapshot.rates
            }
        }

        do {
            let rates = try await ratesFromNetwork()
            if let snapshot, snapshot.isFresh(at: now(), ttl: ttl) {
                return snapshot.rates
            }

            let refreshed = RateSnapshot(rates: rates, fetchedAt: now())
            // A failed write must not fail rates we already have in memory.
            try? storage.save(refreshed)
            snapshot = refreshed
            return rates
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            if let fallback = diskSnapshot ?? snapshot {
                return fallback.rates
            }
            if let seed {
                return seed
            }
            throw error
        }
    }

    /// NOTE: Prevent actor reentrancy
    private func ratesFromNetwork() async throws -> ExchangeRates {
        if let inFlight {
            return try await inFlight.value
        }

        let task = Task { [source] in try await source.fetchRates() }
        inFlight = task
        defer { inFlight = nil }
        return try await task.value
    }
}
