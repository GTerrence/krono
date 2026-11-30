# Krono

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![CI](https://github.com/GTerrence/krono/actions/workflows/ci.yml/badge.svg)](https://github.com/GTerrence/krono/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6%20%C2%B7%20Strict%20Concurrency-F05138?logo=swift&logoColor=white)
![Platform](https://img.shields.io/badge/iOS-26%2B-000000?logo=apple&logoColor=white)
![Dependencies](https://img.shields.io/badge/Dependencies-Zero%203rd--Party-34C759)

**Zero-input personal expense tracker and multi-currency velocity dashboard for iOS.**

Krono eliminates manual expense logging. Triggered via iOS **Back Tap / Shortcuts** (`AppIntents`) while viewing an Indonesian payment confirmation screen (m-BCA, myBCA, OVO, GoFood, ShopeePay, or QRIS receipts), Krono runs on-device Vision OCR, presents an interactive floating confirmation snippet, auto-categorizes the merchant, converts the spend against cached live FX rates (`IDR` → `EUR`, `JPY`, `SGD`, `SEK`), and refreshes an interactive Home Screen widget—all with **zero third-party dependencies**.

---

## Demo & Screenshots

> https://github.com/user-attachments/assets/6315283b-bf3d-45f8-ba6b-9108f55ccb33

### Screenshots

<!--
TODO: Drag and drop your screenshots into a GitHub draft issue/PR/web editor and replace each
`<GITHUB_ASSET_URL>` below with its `https://github.com/user-attachments/assets/...` URL.
Tip: If the images render too tall on desktop, use `<img src="<URL>" width="240" alt="..." />` inside the table cells.
-->

| Ledger & Weekly Velocity | Verify & Edit Sheet |
| :---: | :---: |
| <img width="585" height="1266" alt="IMG_5347" src="https://github.com/user-attachments/assets/fec11eec-a96b-4e0e-a164-c59768aac9dc" /> | <img width="585" height="1266" alt="IMG_5348" src="https://github.com/user-attachments/assets/c34ebaff-c60f-4c65-9032-4534caacf374" /> |

---

## Key Surfaces & Features

1. **Floating OCR Confirmation Snippet (`AppIntents` + `SnippetIntent`)**
   - Triggered from a Shortcut mapped to Back Tap (`LogScreenshotExpenseIntent`).
   - Downsamples the screenshot, runs bilingual Vision OCR (`en-US` / `id-ID`), extracts the amount and merchant (prompting via `$merchant.requestValue` if no merchant is detected), predicts the category, and converts the IDR total using the cached FX rate for the active widget currency.
   - Presents `ReceiptConfirmationView` with one-tap **Save Expense** (`SaveExpenseDraftIntent`), an amber verification warning when OCR confidence is low or totals conflict, and an **Edit Details** deep link (`krono://edit-draft`) to fine-tune in-app before saving.

2. **Main Ledger & Weekly Velocity Dashboard (`SwiftUI` + `Swift Charts`)**
   - **Spending Summary Card:** Displays today's total spend, a currency switcher (`IDR`, `EUR`, `JPY`, `SGD`, `SEK`), a Monday–Sunday `Swift Charts` bar chart (`WeeklyVelocityChart`) paired with the week-to-date daily average, and a percentage delta badge vs. yesterday.
   - **Grouped Transaction Feed:** Outflows grouped chronologically by day with daily totals, category icon tiles and labels, primary `IDR` + converted secondary currency amounts (defaulting to `EUR` when `IDR` is selected), and month-by-month filtering via a `UIDatePicker(.yearAndMonth)` wheel sheet (`MonthPickerSheet`).

3. **Verify & Edit Sheet (`EditTransactionSheet`)**
   - Opened by tapping any transaction row or via the `krono://edit-draft` deep link from the confirmation snippet.
   - Supports editing merchant name, amount, and category (`Food & Drink`, `Transport`, `Shopping`, `Bills`, `Others`), live multi-currency preview (`EUR`, `JPY`, `SGD`, `SEK`) with market rate disclosure, and deletion for saved expenses.

4. **Interactive Home Screen Widget (`WidgetKit`)**
   - `.systemMedium` widget displaying today's total spend, transaction count, relative last-updated timestamp, and converted foreign-currency total.
   - Includes an interactive `AppIntent` pill (`CycleWidgetCurrencyIntent`) to cycle between `EUR` → `JPY` → `SGD` → `SEK` directly on the Home Screen (stored in App Group `UserDefaults` and shared with the OCR confirmation snippet), plus a pre-scheduled midnight timeline reset.

---

## Architecture

Business logic is isolated inside a single local Swift Package (`KronoPackages`, Swift 6 language mode) linked by both `Krono` and `KronoWidgetExtension`. Because `CoreDomain` stays free of UIKit/iOS-only APIs, package unit tests run natively on macOS without booting an iOS Simulator.

```mermaid
flowchart TD
    App["Krono App (SwiftUI & AppIntents)"]
    Widget["KronoWidgetExtension (WidgetKit)"]
    Shared["Shared Sources (Theme & App Group Helpers)"]

    subgraph Package["KronoPackages (Local Swift 6 Package)"]
        OCR["CoreReceiptParser"]
        FX["CoreCurrencyEngine"]
        DB["CorePersistence"]
        Domain["CoreDomain"]

        OCR --> Domain
        FX --> Domain
        DB --> Domain
    end

    App --> Shared
    Widget --> Shared
    App --> Package
    Widget --> Package
    Shared --> Package
```

| Module | Used By | Responsibilities & System Boundaries |
| :--- | :--- | :--- |
| **`CoreDomain`** | App, Widget, Shared, all `Core*` | Pure Swift value objects (`Money`, `CurrencyCode`, `Transaction`, `ExpenseCategory`, `ParsedReceipt`) and engine/repository protocols. |
| **`CoreCurrencyEngine`** | App, Widget, Shared | `FrankfurterAPIClient` (`api.frankfurter.dev`), `CurrencyStore` actor (24h TTL cache + bundled seed fallback), and synchronous `CachedCurrencyConverter`. |
| **`CorePersistence`** | App, Widget, Shared | Shared App Group SwiftData container (`Krono.store`) and `TransactionRepository` (`ModelActor`) with `AsyncStream<Void>` change notifications. |
| **`CoreReceiptParser`** | App (`AppIntents`) | `ImageDownsampler` (`ImageIO`), `VisionTextRecognizer` (`Vision`), `RegexBuilder` amount/merchant extraction, and 3-tier `CategoryClassifier` (`NaturalLanguage`). |
| **`Shared`** | App, Widget | Compiled into both targets: design tokens (`KronoTheme`, `KronoTypography`), asset catalog, `SharedRateStorage`, and `WidgetCurrencyPreferences`. |

---

## Architectural Decision Records (ADRs)

### 1. Exact Financial Math with `Decimal` & Banker's Rounding
- **Decision:** All monetary amounts, FX rates, and conversion math use `Decimal` exclusively—never `Double` or `Float`. `Money` rejects negative values and rounds at initialization using `NSDecimalRound` with `.bankers` rounding against each currency's explicit `minorUnitDigits` (`0` for `IDR`/`JPY`, `2` for `EUR`/`SGD`/`SEK`).
- **Why:** Prevents binary floating-point drift in multi-currency totals and matches whole-unit rupiah/yen accounting. OCR amount parsing (`ReceiptAmountExtractor`) and manual input (`EditTransactionViewModel`) construct `Decimal` directly from normalized strings, and `ExchangeRates` serializes cached rates to disk as decimal strings (`[String: String]`) so local caches never round-trip through `Double`.

### 2. Strict Concurrency & Actor-Isolated Shared State
- **Decision:** `KronoPackages` compiles in **Swift 6 language mode**, and both Xcode targets (`Krono` and `KronoWidgetExtension`) enforce `SWIFT_STRICT_CONCURRENCY = complete` with `SWIFT_APPROACHABLE_CONCURRENCY = YES` (`Krono` additionally defaults to `MainActor` isolation for SwiftUI views and view models, while `KronoWidgetExtension` stays `nonisolated` for background `TimelineProvider` execution).
  - `CurrencyStore` is an `actor` that coalesces concurrent network refreshes through a single in-flight `Task` (preventing actor-reentrancy races), caches live Frankfurter rates to an App Group JSON file (`exchange-rates.json`) with a 24-hour TTL, and falls back gracefully to stale disk cache or `ExchangeRates.bundledSeed` offline.
  - `CachedCurrencyConverter` reads directly from `SharedRateStorage` (falling back to the bundled seed) so `AppIntents` and `WidgetKit` render conversions instantaneously without blocking on network I/O.
  - `TransactionRepository` is a SwiftData `ModelActor` isolating all database operations on `Krono.store` and publishing save notifications via an `AsyncStream<Void>` (`bufferingNewest(1)`).

### 3. Memory-Safe Vision OCR & 3-Tier Auto-Categorization
- **Decision:** Before passing screenshots to Vision, `ImageDownsampler` decodes images via `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceThumbnailMaxPixelSize` (`1600px` for OCR, `160px` for confirmation snippet thumbnails), immediate caching, and EXIF rotation applied.
- **Why:** Avoids decompressing full-resolution Retina screenshots into memory during background `AppIntent` execution.
- **Parsing & Categorization (`CoreReceiptParser`):**
  - `VisionTextRecognizer` runs `RecognizeTextRequest` (`.accurate`, `en-US` + `id-ID`). `ReceiptAmountExtractor` uses Swift `RegexBuilder` with contextual ranking (total keywords, currency prefix/suffix, bottom-most line) and flags low confidence on weak OCR (`< 0.5`) or conflicting totals; `MerchantNameExtractor` strips UI chrome and iOS Back Tap overlay banners (`"Double Tap Detected"`, `"Ketuk Bagian Belakang"`).
  - `CategoryClassifier` resolves every receipt into one of 5 fixed categories in 3 deterministic tiers:
    1. **Tier 1 — Merchant Memory:** Looks up the most recent category used for the normalized merchant name in `TransactionRepository`.
    2. **Tier 2 — Localized Keyword Rules:** Matches merchant and non-chrome receipt lines against Indonesian and international receipt keywords (`ReceiptVocabulary`).
    3. **Tier 3 — On-Device Semantic Fallback:** Measures English `NLEmbedding` word distance (isolated inside the `NLEmbeddingWordDistance` actor) against category anchor words (`restaurant`/`cafe`/`coffee`, `transit`/`taxi`/`bus`, `retail`/`store`/`market`, `bill`/`utility`/`invoice`), defaulting to `.others`.

### 4. Resilient `AppIntents` Snippet Confirmation & Deep-Link Handoff
- **Decision:** `LogScreenshotExpenseIntent` returns a `ReceiptConfirmationSnippetIntent` with an inline `SaveExpenseDraftIntent` button and a `krono://edit-draft` deep link for corrections. Because every transaction requires explicit confirmation in the snippet or edit sheet before persistence, saved ledger entries are always user-verified without needing a post-save verification flag.
- **Why:** Users confirm accurate OCR scans in one tap without leaving their payment app, while edge cases hand off through `DeepLinkHandler` into `EditTransactionSheet` pre-populated with the parsed draft. An in-memory `ExpenseDraftStatusStore` tracks saved `draftID`s so iOS's post-action snippet reload switches cleanly to `"Saved to <Category>"` and prevents duplicate writes.

### 5. SwiftUI-First with Targeted UIKit Interop & Zero Dependencies
- **Decision:** Built natively with SwiftUI (`@Observable` view models and `TransactionStore`, `Swift Charts`, SF Symbols 6, Apple HIG semantic styling) and drops down to UIKit via `UIViewRepresentable` only where SwiftUI has a gap—specifically `YearMonthDatePicker` wrapping `UIDatePicker` in `.yearAndMonth` wheel mode.
- **Why:** Keeps the codebase lean, maintainable, and free of third-party SDK risk or binary bloat.

---

## Project Layout

```text
.
├── Krono/                          # Main iOS app target (SwiftUI, @Observable, AppIntents)
│   ├── Extensions/                 # Category presentation helpers
│   ├── Intents/                    # LogScreenshotExpenseIntent, ReceiptConfirmationSnippetIntent, SaveExpenseDraftIntent
│   ├── Models/                     # FetchState
│   ├── Routing/                    # krono:// deep-link handler
│   ├── Stores/                     # Observable TransactionStore & WidgetKit reloader
│   ├── Theme/                      # App-level SwiftUI view modifiers & styles
│   ├── ViewModels/                 # LedgerViewModel, EditTransactionViewModel, LedgerSnapshotBuilder
│   ├── Views/                      # LedgerView, EditTransactionSheet, MonthPickerSheet, Snippet UI
│   └── KronoPackages/              # Local Swift 6 SPM package
│       ├── Sources/
│       │   ├── CoreDomain/         # Pure Swift value objects & repository/engine protocols
│       │   ├── CoreCurrencyEngine/ # Frankfurter API client, CurrencyStore actor, offline cache
│       │   ├── CorePersistence/    # Shared App Group SwiftData container & ModelActor repository
│       │   └── CoreReceiptParser/  # ImageIO downsampler, Vision OCR, RegexBuilder parser, 3-tier classifier
│       └── Tests/                  # Swift Testing suites (CoreDomain, CoreCurrencyEngine, CorePersistence, CoreReceiptParser)
├── KronoWidget/                    # WidgetKit extension (.systemMedium + CycleWidgetCurrencyIntent)
├── Shared/                         # Design tokens, asset catalog, Calendar & App Group currency/rate helpers
├── .github/workflows/ci.yml        # GitHub Actions: Swift package tests (macos-26) + SwiftFormat lint
├── .pre-commit-config.yaml         # Pinned SwiftFormat pre-commit hook
└── .swiftformat                    # Authoritative formatting configuration (Airbnb-inspired)
```

---

## Setting Up Back Tap Capture (On-Device)

To use Krono's zero-typing flow on an iPhone:

1. Open the Apple **Shortcuts** app and create a new shortcut:
   - Action 1: **Take Screenshot**
   - Action 2: **Log Screenshot Expense** (from Krono) — connect its `Screenshot` input to the previous action's output.
2. Go to **Settings → Accessibility → Touch → Back Tap → Double Tap** (or Triple Tap) and assign your new shortcut.
3. Open an IDR payment confirmation screen and double-tap the back of your iPhone.

---

## Getting Started

### Prerequisites
- **macOS 26** with **Xcode 26.4** (iOS 26 SDK, `swift-tools-version: 6.3`)
- **SwiftFormat 0.64.4** (optional, for local lint/format checks; install hooks with `pre-commit install`)

### Running Unit Tests

All package tests use **Swift Testing** (`Testing` framework) with injected fakes and zero network calls:

```bash
cd Krono/KronoPackages
swift test
```

> **Note:** `swift test` requires full Xcode rather than CommandLineTools. If `xcode-select` points to CommandLineTools, prefix with `DEVELOPER_DIR=/Applications/Xcode.app`.

### Building the iOS App

```bash
xcodebuild -project Krono.xcodeproj \
  -scheme Krono \
  -sdk iphonesimulator \
  -configuration Debug \
  build CODE_SIGNING_ALLOWED=NO
```

> **Signing & App Group:** Shared persistence (`SwiftData`) and cached FX rates rely on an App Group container (`group.id.terrencepramono.krono`). To run on a simulator or physical device with shared AppIntent + WidgetKit storage, select your Apple Development Team and update the App Group identifier in `Krono/Krono.entitlements`, `KronoWidgetExtension.entitlements`, and `PersistenceStore.appGroupIdentifier`.

### Linting & Formatting

CI validates formatting repository-wide against `.swiftformat`:

```bash
swiftformat --lint --config .swiftformat .
```
