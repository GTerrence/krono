@testable import CoreCurrencyEngine
import CoreDomain
import Foundation
import Testing

private let day: TimeInterval = 24 * 60 * 60

private func decimal(_ string: String) throws -> Decimal {
    try #require(Decimal(string: string))
}

private func idr(_ amount: Decimal) throws -> Money {
    try Money(amount: amount, currency: .idr)
}

private final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var instant: Date

    var now: @Sendable () -> Date {
        { [self] in lock.withLock { instant } }
    }

    init(_ instant: Date = Date(timeIntervalSince1970: 1_800_000_000)) {
        self.instant = instant
    }
}

private final class MemoryRateStorage: RateStorage, @unchecked Sendable {
    private let lock = NSLock()
    private let failSave: Bool
    private var value: RateSnapshot?
    private var loads = 0
    private var saves = 0

    var snapshot: RateSnapshot? {
        lock.withLock { value }
    }

    var loadCount: Int {
        lock.withLock { loads }
    }

    var saveCount: Int {
        lock.withLock { saves }
    }

    init(_ value: RateSnapshot? = nil, failSave: Bool = false) {
        self.value = value
        self.failSave = failSave
    }

    func load() -> RateSnapshot? {
        lock.withLock {
            loads += 1
            return value
        }
    }

    func save(_ snapshot: RateSnapshot) throws {
        if failSave {
            throw CocoaError(.fileWriteUnknown)
        }
        lock.withLock {
            saves += 1
            value = snapshot
        }
    }
}

private actor StubRateSource: RateSource {
    private(set) var callCount = 0

    private let rates: ExchangeRates?
    private let delay: Duration?

    init(rates: ExchangeRates? = .bundledSeed, delay: Duration? = nil) {
        self.rates = rates
        self.delay = delay
    }

    func fetchRates() async throws -> ExchangeRates {
        callCount += 1
        if let delay {
            try await Task.sleep(for: delay)
        }
        guard let rates else {
            throw URLError(.notConnectedToInternet)
        }
        return rates
    }
}

private func makeStore(
    source: StubRateSource = StubRateSource(),
    storage: MemoryRateStorage = MemoryRateStorage(),
    seed: ExchangeRates? = .bundledSeed,
    clock: TestClock = TestClock()
) -> CurrencyStore {
    CurrencyStore(source: source, storage: storage, seed: seed, now: clock.now)
}

struct CurrencyStoreTests {
    @Test
    func convertsIDRWithPublishedRatesAndBankersRounding() async throws {
        let store: any CurrencyConverting = makeStore()

        let conversion = try await store.convert(idr(45000), to: .eur)
        let expected = try Money(amount: decimal("2.65"), currency: .eur)
        #expect(conversion.money == expected)
        #expect(conversion.publishedOn == "2026-10-28")

        let tie = try ExchangeRates(perIDR: [.eur: decimal("1.005")], publishedOn: "2026-10-31")
        let tieStore = makeStore(source: StubRateSource(rates: tie), storage: MemoryRateStorage(failSave: true))
        #expect(try await tieStore.convert(idr(1), to: .eur).money.amount == 1)
    }

    @Test
    func rejectsNonIDRSourceAmounts() async {
        let store = makeStore()
        await #expect(throws: CurrencyStoreError.unsupportedSourceCurrency(.eur)) {
            try await store.convert(Money(amount: 5, currency: .eur), to: .jpy)
        }
    }

    @Test
    func servesFreshDiskSnapshotAndPromotesItToMemoryWithoutTouchingDiskAgain() async throws {
        let source = StubRateSource()
        let clock = TestClock()
        let storage = MemoryRateStorage(RateSnapshot(rates: .bundledSeed, fetchedAt: clock.now()))
        let store = makeStore(source: source, storage: storage, clock: clock)

        _ = try await store.convert(idr(1000), to: .eur)
        _ = try await store.convert(idr(1000), to: .jpy)

        let calls = await source.callCount
        #expect(calls == 0)
        #expect(storage.loadCount == 1)
    }

    @Test
    func refreshesExpiredSnapshotAndPersistsIt() async throws {
        let clock = TestClock()
        let expired = RateSnapshot(rates: .bundledSeed, fetchedAt: clock.now().addingTimeInterval(-day - 1))
        let storage = MemoryRateStorage(expired)
        let refreshed = ExchangeRates(perIDR: [.eur: Decimal(1)], publishedOn: "2026-10-31")
        let store = makeStore(source: StubRateSource(rates: refreshed), storage: storage, clock: clock)

        let conversion = try await store.convert(idr(10), to: .eur)

        #expect(conversion.money.amount == 10)
        #expect(conversion.publishedOn == "2026-10-31")
        #expect(storage.snapshot?.rates == refreshed)
        #expect(storage.snapshot?.fetchedAt == clock.now())
    }

    @Test
    func keepsWorkingWhenTheDiskWriteFails() async throws {
        let storage = MemoryRateStorage(failSave: true)
        let store = makeStore(storage: storage)

        let first = try await store.convert(idr(1000), to: .eur)
        let second = try await store.convert(idr(1000), to: .eur)

        #expect(first == second)
        #expect(storage.snapshot == nil)
    }

    @Test
    func fallsBackToStaleRatesThenSeedWhenOffline() async throws {
        let clock = TestClock()
        let expired = RateSnapshot(rates: .bundledSeed, fetchedAt: clock.now().addingTimeInterval(-2 * day))
        let staleStore = makeStore(
            source: StubRateSource(rates: nil),
            storage: MemoryRateStorage(expired),
            clock: clock
        )

        let stale = try await staleStore.convert(idr(1000), to: .eur)
        #expect(stale.publishedOn == "2026-10-28")

        let seed = ExchangeRates(perIDR: [.eur: Decimal(2)], publishedOn: "2020-01-01")
        let seedStore = makeStore(source: StubRateSource(rates: nil), seed: seed)
        let seeded = try await seedStore.convert(idr(10), to: .eur)
        #expect(seeded.money.amount == 20)

        let emptyStore = makeStore(source: StubRateSource(rates: nil), seed: nil)
        await #expect(throws: URLError.self) {
            try await emptyStore.convert(idr(10), to: .eur)
        }
    }

    @Test
    func reportsMissingCurrencyWhenTheProviderSkipsIt() async {
        let store = makeStore(source: StubRateSource(rates: ExchangeRates(perIDR: [:], publishedOn: "2026-10-31")))
        await #expect(throws: CurrencyStoreError.missingRate(.sek)) {
            try await store.convert(idr(10), to: .sek)
        }
    }

    @Test
    func coalescesConcurrentConversionsIntoOneRequest() async throws {
        let source = StubRateSource(delay: .milliseconds(50))
        let storage = MemoryRateStorage()
        let store = makeStore(source: source, storage: storage)

        async let euro = try store.convert(idr(1000), to: .eur)
        async let yen = try store.convert(idr(1000), to: .jpy)
        _ = try await (euro, yen)

        let calls = await source.callCount
        #expect(calls == 1)
        #expect(storage.loadCount == 1)
        #expect(storage.saveCount == 1)
    }

    @Test
    func fileStorageRoundTripsAndTreatsUnreadableDataAsAMiss() {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }

        let fileURL = directory.appendingPathComponent("rates.json")
        let storage = FileRateStorage(fileURL: fileURL)
        #expect(storage.load() == nil)

        let written = RateSnapshot(rates: .bundledSeed, fetchedAt: Date(timeIntervalSince1970: 1_800_000_000))
        try? storage.save(written)
        #expect(storage.load() == written)

        try? Data("not json".utf8).write(to: fileURL)
        #expect(storage.load() == nil)
    }

    @Test
    func cachedConverterUsesStoredRatesThenSeedAndRejectsNonIDR() async throws {
        let customRates = ExchangeRates(perIDR: [.eur: Decimal(2)], publishedOn: "2026-11-01")
        let cached: any CurrencyConverting = CachedCurrencyConverter(
            storage: MemoryRateStorage(RateSnapshot(rates: customRates, fetchedAt: Date()))
        )
        let fromDisk = try await cached.convert(idr(10), to: .eur)
        #expect(fromDisk.money.amount == 20)
        #expect(fromDisk.publishedOn == "2026-11-01")

        let seeded: any CurrencyConverting = CachedCurrencyConverter(storage: MemoryRateStorage())
        let fromSeed = try await seeded.convert(idr(45000), to: .eur)
        try #expect(fromSeed.money == Money(amount: decimal("2.65"), currency: .eur))

        await #expect(throws: CurrencyStoreError.unsupportedSourceCurrency(.eur)) {
            try await seeded.convert(Money(amount: 5, currency: .eur), to: .jpy)
        }
    }
}
