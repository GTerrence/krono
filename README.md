# Krono

[![CI](https://github.com/GTerrence/krono/actions/workflows/ci.yml/badge.svg)](https://github.com/GTerrence/krono/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6.0%20Strict%20Concurrency-F05138?logo=swift&logoColor=white)
![Platform](https://img.shields.io/badge/iOS-26%2B-000000?logo=apple&logoColor=white)
![Dependencies](https://img.shields.io/badge/Dependencies-Zero%203rd--Party-34C759)

**Zero-input personal expense tracker and multi-currency velocity dashboard for iOS.**

Krono eliminates manual expense logging. Triggered via iOS **Back Tap / Shortcuts** (`AppIntents`) while viewing a payment confirmation screen (QRIS, BCA, GoPay, ShopeePay, Wise), Krono runs on-device Vision OCR, surfaces an interactive floating confirmation snippet, auto-categorizes the merchant, converts the spend against cached live FX rates (`IDR` → `EUR`, `JPY`, `SGD`, `SEK`), and refreshes an interactive Home Screen widget—all with **zero third-party dependencies**.

---

## Demo

<!--
TODO: Replace this placeholder with your demo video or GIF.
- For a GitHub-hosted video: drag and drop your `.mov`/`.mp4` into a GitHub issue/PR or the web editor and paste the generated `https://github.com/user-attachments/assets/...` URL here.
- For a local GIF: commit it under `docs/demo.gif` and replace the block below with `![Krono Demo](docs/demo.gif)`.
-->

> **[Demo Video Placeholder]**
>
> _Drop demo recording here showing the end-to-end flow: payment confirmation screen → iOS Back Tap → floating `SnippetIntent` confirmation banner → one-tap save → Home Screen widget update._

---

## Key Surfaces & Features

1. **Floating OCR Confirmation Snippet (`AppIntents` + `SnippetIntent`)**
   - Triggered from a Shortcut mapped to Back Tap (`LogScreenshotExpenseIntent`).
   - Downsamples the screenshot, runs bilingual Vision OCR (`en-US` / `id-ID`), extracts the amount & merchant, predicts the category, and converts the total using the cached FX rate.
   - Presents `ReceiptConfirmationView` with one-tap **Save Expense** (`SaveExpenseDraftIntent`), a low-confidence amber verification warning when OCR signals are uncertain, and an **Edit Details** deep link (`krono://edit-draft`) to fine-tune in-app before saving.

2. **Main Ledger & 7-Day Velocity Dashboard (`SwiftUI` + `Swift Charts`)**
   - **Spending Summary Card:** Displays today's total spend, a currency switcher (`IDR`, `EUR`, `JPY`, `SGD`, `SEK`), a 7-day `Swift Charts` bar chart comparing daily spend against the rolling daily average, and a delta badge vs. yesterday.
   - **Grouped Transaction Feed:** Outflows grouped chronologically by day with auto-assigned category badges, primary `IDR` + converted foreign amounts, and month-by-month filtering via a native `UIDatePicker(.yearAndMonth)` wheel sheet.

3. **Verify & Edit Sheet**
   - Fallback manual editing for merchant name, amount, category (`Food & Drink`, `Transport`, `Shopping`, `Bills`, `Others`), live multi-currency preview with market rate disclosure, and deletion.

4. **Interactive Home Screen Widget (`WidgetKit`)**
   - `.systemMedium` widget displaying today's total spend, transaction count, relative last-updated timestamp, and converted foreign-currency total.
   - Includes an interactive `AppIntent` pill (`CycleWidgetCurrencyIntent`) to cycle between `EUR` → `JPY` → `SGD` → `SEK` directly on the Home Screen, plus a pre-scheduled midnight timeline reset.

---

## Architecture

Business logic is isolated inside a single local Swift Package (`KronoPackages`, Swift 6 language mode) so it is shared cleanly across the Main App, `AppIntents`, and `WidgetKit` extension—and unit tests run natively on macOS in milliseconds without booting an iOS Simulator.

```mermaid
flowchart TD
    subgraph Targets["Xcode Targets"]
        App["Krono App (SwiftUI, @Observable, AppIntents)"]
        Widget["KronoWidgetExtension (WidgetKit, Interactive Intent)"]
        Shared["Shared (Theme Tokens, App Group Helpers)"]
    end

    subgraph SPM["KronoPackages (Local Swift 6 Package)"]
        Domain["CoreDomain (Money, CurrencyCode, Transaction, Protocols)"]
        FX["CoreCurrencyEngine (CurrencyStore, CachedCurrencyConverter, FrankfurterAPIClient)"]
        OCR["CoreReceiptParser (ImageDownsampler, VisionTextRecognizer, RegexBuilder, CategoryClassifier)"]
        DB["CorePersistence (PersistenceStore, TransactionRepository)"]
    end

    subgraph System["Apple Frameworks & External APIs"]
        Vision["Vision + ImageIO + NaturalLanguage"]
        SwiftData["SwiftData (App Group Store)"]
        Frankfurter["Frankfurter FX API (api.frankfurter.dev)"]
    end

    App --> Shared
    Widget --> Shared
    App --> Domain
    App --> FX
    App --> OCR
    App --> DB
    Widget --> Domain
    Widget --> FX
    Widget --> DB

    FX --> Domain
    OCR --> Domain
    DB --> Domain

    FX --> Frankfurter
    OCR --> Vision
    DB --> SwiftData
```

---

## Architectural Decision Records (ADRs)

### 1. Exact Financial Math with `Decimal` & Banker's Rounding
- **Decision:** All monetary amounts, FX rates, and conversions use `Decimal` exclusively—never `Double` or `Float`. `Money` enforces non-negative values and rounds at initialization using `NSDecimalRound` with `.bankers` rounding against each currency's explicit `minorUnitDigits` (`0` for `IDR`/`JPY`, `2` for `EUR`/`SGD`/`SEK`).
- **Why:** Eliminates binary floating-point drift in multi-currency totals and matches real-world rupiah/yen whole-unit accounting. Even OCR string-to-number parsing in `ReceiptAmountExtractor` constructs `Decimal` directly from normalized strings.

### 2. Strict Concurrency & Actor-Isolated Shared State
- **Decision:** `KronoPackages` compiles in **Swift 6 language mode** and the app target enforces `SWIFT_STRICT_CONCURRENCY = complete` with default `MainActor` isolation.
  - `CurrencyStore` is an `actor` that coalesces concurrent network refreshes through a single in-flight `Task` (preventing actor-reentrancy thundering herds), caches rates to an App Group JSON file with a 24-hour TTL, and falls back gracefully to disk cache or bundled seed rates offline.
  - `CachedCurrencyConverter` reads directly from the shared disk snapshot so `AppIntents` and `WidgetKit` render conversions instantaneously without blocking on network I/O.
  - `TransactionRepository` is a SwiftData `ModelActor` isolating all database operations and exposing an `AsyncStream<Void>` (`bufferingNewest(1)`) so the UI stays reactive across saves without Combine boilerplate.

### 3. Memory-Safe Vision OCR & 3-Tier Auto-Categorization
- **Decision:** Before handing screenshots to Vision, `ImageDownsampler` decodes images via `CGImageSourceCreateThumbnailAtIndex` with `kCGImageSourceThumbnailMaxPixelSize` (`1600px` for OCR, `160px` for confirmation snippet thumbnails) and EXIF orientation applied.
- **Why:** Avoids decompressing full-resolution Retina screenshots into memory, keeping extension peak RAM comfortably under iOS memory limits.
- **Categorization Pipeline (`CategoryClassifier`):** Every receipt is assigned one of 5 fixed categories without custom tag management:
  1. **Tier 1 — Merchant Memory:** Checks `TransactionRepository` for the most recent category used for the normalized merchant name.
  2. **Tier 2 — Localized Keyword Rules:** Matches merchant and non-chrome receipt lines against Indonesian & international receipt keywords (e.g., QRIS/GoPay/merchant vocabularies).
  3. **Tier 3 — On-Device Semantic Fallback:** Uses `NaturalLanguage` (`NLEmbedding`) word distance against category anchor words (`restaurant`/`cafe`/`coffee`, `transit`/`taxi`/`bus`, `retail`/`store`/`market`, `bill`/`utility`/`invoice`), defaulting to `.others`.

### 4. Resilient `AppIntents` Snippet Confirmation & Deep-Link Handoff
- **Decision:** `LogScreenshotExpenseIntent` returns a `ReceiptConfirmationSnippetIntent` with an inline `SaveExpenseDraftIntent` button and a `krono://edit-draft` deep link for corrections.
- **Why:** Users confirm accurate OCR scans in one tap without leaving their payment app, while edge cases hand off smoothly into `EditTransactionSheet` pre-populated with the parsed draft. An in-memory `ExpenseDraftStatusStore` tracks saved draft IDs so iOS's post-action snippet reload transitions cleanly to a `"Saved"` confirmation state and prevents duplicate writes.

### 5. SwiftUI-First with Targeted UIKit Interop & Zero Dependencies
- **Decision:** Built natively with SwiftUI (`@Observable` view models, `Swift Charts`, SF Symbols 6, Apple HIG semantic styling) and drops down to UIKit via `UIViewRepresentable` only where SwiftUI has a gap—specifically `YearMonthDatePicker` wrapping `UIDatePicker` in `.yearAndMonth` wheel mode.
- **Why:** Keeps the codebase lean, maintainable, and free of third-party SDK risk or binary bloat.

---

## Project Layout

```text
.
├── Krono/                          # Main iOS app target (SwiftUI, @Observable, AppIntents)
│   ├── Intents/                    # LogScreenshotExpenseIntent, ReceiptConfirmationSnippetIntent, SaveExpenseDraftIntent
│   ├── Routing/                    # krono:// deep-link handler
│   ├── Stores/                     # Observable TransactionStore & WidgetKit reloader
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
├── Shared/                         # Design tokens, asset catalog, App Group currency/rate helpers
├── .github/workflows/ci.yml        # GitHub Actions: Swift package tests (macos-26) + SwiftFormat lint
└── .swiftformat                    # Authoritative formatting configuration (Airbnb-inspired)
```

---

## Setting Up Back Tap Capture (On-Device)

To use Krono's zero-typing flow on an iPhone:

1. Open the Apple **Shortcuts** app and create a new shortcut:
   - Action 1: **Take Screenshot**
   - Action 2: **Log Screenshot Expense** (from Krono) — connect its `Screenshot` input to the previous action's output.
2. Go to **Settings → Accessibility → Touch → Back Tap → Double Tap** (or Triple Tap) and assign your new shortcut.
3. Open any payment confirmation screen and double-tap the back of your iPhone.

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

> **Signing & App Group:** Shared persistence (`SwiftData`) and cached FX rates rely on an App Group container (`group.id.terrencepramono.krono`). To run on a simulator or physical device with shared AppIntent + WidgetKit storage, select your Apple Development Team and update the App Group identifier in both the `Krono` and `KronoWidgetExtension` targets as well as `PersistenceStore.appGroupIdentifier`.

### Linting & Formatting

CI validates formatting repository-wide against `.swiftformat`:

```bash
swiftformat --lint --config .swiftformat .
```
