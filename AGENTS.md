# AGENTS.md

Krono is an iOS expense tracker plus a standalone local Swift package for domain code. Early-stage repo; CI covers only package tests and formatting. The product constraints below are the intended architecture, not all implemented yet.

## Product intent

- Expense-only, outflow-only tracker. Do not add income, transfer, balance, or budgeting features unless explicitly asked.
- Zero manual typing is the core flow: the user triggers an AppIntent via Back Tap / Shortcuts while viewing a payment confirmation (QRIS, BCA, GoPay, Wise). The app runs Vision OCR, shows an instant floating confirmation/edit snippet, then saves the expense.
- Auto-categorize the merchant from OCR text, and convert the amount using cached live FX rates for IDR, EUR, JPY, SGD, and SEK.
- A Home Screen widget is interactive and shows 7-day spending velocity. Refresh it after every saved expense.
- Manual entry/edit screens are fallbacks, not the primary path.

## Architecture

- UIKit + SwiftUI interop: build UIKit programmatically (no storyboards/XIBs). List screens use `UICollectionViewDiffableDataSource` with a Coordinator; host SwiftUI charts via `UIHostingConfiguration`; present SwiftUI sheets with `UIHostingController`.
- Strict concurrency everywhere (`-strict-concurrency=complete`): isolate caches and persistence in actors, and avoid shared mutable state across the app, AppIntents, and widget.
- Money is `Decimal` only, rounded with `.bankers`. Never use `Double`/`Float` for amounts, rates, or conversion math.
- AppIntents (with an interactive confirmation snippet) and WidgetKit share one App Group database with the main app.
- Keep a single local Swift package and zero third-party dependencies. All targets and extensions stay inside it.

## Design

- Follow Apple HIG with native components and SF Symbols 6; do not introduce a custom design language.
- Use semantic system colors such as `systemGroupedBackground`; never hardcode light/dark colors. Every screen must work in both appearances.
- Render all currency numbers with `.font(.system(.title, design: .rounded).monospacedDigit())`.
- Prefer stack spacing over padding for gaps between sibling views. Express layout rhythm with `VStack(spacing:)` / `HStack(spacing:)` and nested stacks; reserve padding for insets between content and its container. Prefer `VStack(spacing: 12) { VStack(spacing: 20) { A; B }; C }` over `VStack(spacing: 12) { A.padding(.bottom, 8); B; C }`.

## Layout

- `Krono/` — app sources (SwiftUI). This is an Xcode 26 filesystem-synchronized group, so any new file added here automatically joins the `Krono` app target.
- `Krono/KronoPackages/` — local Swift package (`swift-tools-version: 6.3`, Swift 6 language mode). Product `KronoPackages` exposes target `CoreDomain`; tests live in `Tests/CoreDomainTests`.
- The package is excluded from app-target membership and the app target has no package product dependency on it yet. Do not assume app code can `import CoreDomain`; add the local package/product to the target in Xcode first.
- Put domain logic in `Krono/KronoPackages/Sources/CoreDomain` and UI/app-only code in `Krono/`. No third-party dependencies and no codegen.

## Commands

Run from the repo root unless noted.

- Lint (matches CI): `swiftformat --lint --config .swiftformat .`
- Fix formatting: `swiftformat --config .swiftformat .`
- Package tests: `cd Krono/KronoPackages && swift test`
- Single test: `cd Krono/KronoPackages && swift test --filter <testName>`
- App build (verified): `xcodebuild -project Krono.xcodeproj -target Krono -sdk iphonesimulator -configuration Debug build CODE_SIGNING_ALLOWED=NO`

`-scheme Krono` currently fails with "Supported platforms for the buildables in the current scheme is empty" because no shared scheme is checked in. Use `-target Krono`; Xcode generates user schemes on open. A `-target` build writes to `./build/`, which is not gitignored — remove it after verification.

## Environment

- CI: `macos-26` with Xcode 26.4 (`swift-tools-version 6.3` needs it) and SwiftFormat 0.64.4, pinned in `.github/workflows/ci.yml` and `.pre-commit-config.yaml`.
- App target: iOS 26.0 deployment (project default 26.4), Swift 5 language mode, `SWIFT_STRICT_CONCURRENCY = complete`, default actor isolation `MainActor`.
- Package: Swift 6 language mode and no platform restriction. `swift test` runs on macOS, so `CoreDomain` must stay free of iOS-only APIs (UIKit, etc.) or tests will fail.
- `swift test` requires full Xcode, not CommandLineTools. If you see `xcode-select: error` or `no such module 'Testing'`, prefix commands with `DEVELOPER_DIR=/Applications/Xcode.app` (or run `sudo xcode-select -s /Applications/Xcode.app`).

## Conventions

- `.swiftformat` is authoritative: 4-space indent, 120 columns, alphabetized imports, declarations organized by type, no type MARKs. CI lint runs repo-wide and rejects any unformatted file.
- Tests use Swift Testing (`import Testing`, `@Test`, `#expect`), not XCTest.
- Install git hooks once with `pre-commit install`; the hook runs the pinned SwiftFormat.
- CI never builds the app or runs app-target tests — verify app changes locally.

## Testing principles

- **Goal & rationale:** Minimize the lines written in test files while keeping unit test coverage comprehensive. Avoid test bloat, boilerplate sprawl, and redundant setups; keep suites lean, focused, and consolidated.
- **Consolidate related scenarios:** Do not create multiple test methods with near-identical setups, models, or assertions that differ only slightly. Combine complementary scenarios into an existing cohesive test case.
- **Update existing suites first:** When updating or refactoring a feature, update its existing test files. Do not create new test files for features that already have established tests.
- **No duplicate tests or assertions:** Do not create duplicate test functions for the same scenario. When expanding a test case, extend the existing function or use parameterization.
