import CoreDomain
import Foundation

public enum CurrencyStoreError: Error, Equatable, Sendable {
    case unsupportedSourceCurrency(CurrencyCode)
    case missingRate(CurrencyCode)
}

/// Owns the IDR-based exchange rate cache and the three-step lookup: memory, disk, then network.
///
/// The actor serializes access inside one process. The disk layer is what the app, AppIntents,
/// and the widget actually share, because each of those runs in its own process.
public actor CurrencyStore {
    public struct Conversion: Equatable, Sendable {
        public let money: Money

        /// Business day of the rates used, so the UI can show "as of" and flag stale rates.
        public let publishedOn: String
        public let isRateStale: Bool

        public init(money: Money, publishedOn: String, isRateStale: Bool) {
            self.money = money
            self.publishedOn = publishedOn
            self.isRateStale = isRateStale
        }
    }

    public static let defaultTTL: TimeInterval = 24 * 60 * 60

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
        ttl: TimeInterval = CurrencyStore.defaultTTL,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.source = source
        self.storage = storage
        self.seed = seed
        self.ttl = ttl
        self.now = now
    }

    /// Converts an IDR amount with the freshest rates available.
    ///
    /// Stale rates are returned rather than thrown so an offline expense can still be saved;
    /// `Conversion.isRateStale` lets the UI say so.
    public func convert(_ money: Money, to target: CurrencyCode) async throws -> Conversion {
        guard money.currency == .idr else {
            throw CurrencyStoreError.unsupportedSourceCurrency(money.currency)
        }

        let (snapshot, isRateStale) = try await currentSnapshot()
        guard let rate = snapshot.rates.rate(for: target) else {
            throw CurrencyStoreError.missingRate(target)
        }

        let converted = try Money(amount: money.amount * rate, currency: target)
        return Conversion(money: converted, publishedOn: snapshot.rates.publishedOn, isRateStale: isRateStale)
    }

    private func currentSnapshot() async throws -> (snapshot: RateSnapshot, isRateStale: Bool) {
        if let snapshot, snapshot.isFresh(at: now(), ttl: ttl) {
            return (snapshot, false)
        }

        let diskSnapshot = try? storage.load()
        if let diskSnapshot, diskSnapshot.isFresh(at: now(), ttl: ttl) {
            snapshot = diskSnapshot
            return (diskSnapshot, false)
        }

        do {
            let rates = try await fetchRates()
            let refreshed = RateSnapshot(rates: rates, fetchedAt: now())
            // A failed write leaves the in-memory rate usable, so it must not fail the conversion.
            try? storage.save(refreshed)
            snapshot = refreshed
            return (refreshed, false)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            if let fallback = diskSnapshot ?? snapshot {
                return (fallback, true)
            }
            if let seed {
                return (RateSnapshot(rates: seed, fetchedAt: .distantPast), true)
            }
            throw error
        }
    }

    /// Coalesces concurrent callers (dashboard, widget reload, AppIntent) into one request.
    private func fetchRates() async throws -> ExchangeRates {
        if let inFlight {
            return try await inFlight.value
        }

        let task = Task { [source] in try await source.fetchRates() }
        inFlight = task

        do {
            let rates = try await task.value
            inFlight = nil
            return rates
        } catch {
            inFlight = nil
            throw error
        }
    }
}
