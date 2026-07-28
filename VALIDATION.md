# Validation Record

Validation date: July 27, 2026

## Artifact environment

The project was assembled and portable checks were run in a Linux environment with Swift 6.2.1. Xcode, `xcodebuild`, the iOS 27, iPadOS 27, and macOS 27 SDKs, StoreKitTest’s Apple runtime, SwiftData’s Apple implementation, Foundation Models, Vision, VisionKit, WidgetKit, App Intents, CloudKit, and Apple camera runtimes were not available in this environment.

The Xcode targets are configured for iOS/iPadOS 27.0 and macOS 27.0, complete strict-concurrency checking, and Swift 6 language mode. The project requires an Xcode toolchain containing Swift 6.3 or later for the requested production build.

## Portable checks completed

`./Scripts/validate-portable.sh` completed successfully against the delivered source tree. It performed the following checks:

- Parsed all 168 authored Swift source files with the Swift compiler frontend, excluding package build artifacts.
- Built the portable `PantrioCore` package and ran its complete Swift Testing suite in parallel.
- Parsed every app, widget, share-extension, test, project-management, entitlement, and privacy property list.
- Validated the StoreKit configuration JSON.
- Parsed the OpenStep Xcode project file.
- Verified exactly four native targets: `Pantrio`, `PantrioWidgets`, `PantrioReceiptShare`, and `PantrioTests`.
- Verified all 112 app/extension/hosted-test Swift target sources are present in the correct target’s source build phase.
- Verified the shared `Pantrio` scheme XML, scheme-management property list, and StoreKit configuration reference.
- Verified the iOS/iPadOS 27.0 and macOS 27.0 deployment settings, complete concurrency checking, and Swift 6 language mode are present in the project.
- Scanned Swift source for prohibited patterns: `ObservableObject`, `@Published`, `DispatchQueue`, `AnyView`, `GeometryReader`, and C-style `String(format:)` formatting.
- Verified the local Swift package declares no third-party package dependencies.

Portable test result:

```text
48 tests in 13 suites passed
```

The passing portable suites cover:

- Decimal money, purchase totals, and price reconciliation.
- Inventory quantity changes, low-stock behavior, expiration organization, DST, and calendar boundaries.
- Spending, waste, store, and consumption-time aggregation.
- Barcode normalization and duplicate-product matching.
- Receipt line parsing, weighted produce, discounts, coupons, wrapped names, OCR confusion, and confidence scoring.
- Notification grouping and free-tier gates.
- Backup coding and App Group receipt-inbox I/O.
- Storage-photo candidate filtering, local barcode reuse, Decimal observed quantities, confidence/review requirements, overlapping-photo deduplication without double counting, and safe one-batch reconciliation recommendations.

## Hosted Apple-platform tests included

The `PantrioTests` target contains 16 Swift Testing tests across four suites. These are structurally included in the Xcode test target but require Apple SDKs to execute:

- Three SwiftData relationship and delete-rule tests.
- Two stable App Entity identity tests.
- Eight storage-scan persistence tests covering reusable-product matching, separate dated batches, safe quantity replacement, downward adjustment records, missing and duplicate replacement targets, household isolation, and explicit missing-household rejection.
- Three StoreKitTest entitlement tests for free, lifetime, and annual access.

## Scan a Space implementation checks

Portable validation confirmed that the delivered project contains and references the complete visual inventory feature:

- 18 focused app feature files under `PantrioApp/Features/StorageScan`.
- Core visual-candidate, normalization, inventory-rule, and model-actor import code.
- Camera, Photos, and Files entry paths.
- Vision OCR and barcode evidence extraction.
- Foundation Models image-attachment integration with `OCRTool` and `BarcodeReaderTool` behind an availability-aware analyzer selection.
- Vision-only fallback and mixed-result behavior.
- Mandatory per-candidate review before persistence.
- Conservative overlap deduplication using the strongest supported visible count rather than summing repeated photographs.
- Separate inventory batches by default and explicit reconciliation only for one safe matching active batch.
- Adjustment-event creation when a confirmed reconciliation lowers quantity.
- Home, Inventory, Mac commands, deep links, App Shortcuts, and Quick Add widget entry points.
- Privacy copy explaining temporary photo handling and local processing.

The Swift source for these integrations passed syntax parsing. Framework-level type checking and runtime behavior still require Xcode 27 because the Foundation Models, Vision, camera, SwiftData, and SwiftUI APIs are not present in Linux.

## Checks requiring Xcode 27

The following must still be run on a Mac with the requested Apple SDKs:

- Full type checking and compilation of SwiftUI, SwiftData, Swift Charts, StoreKit 2, StoreKitTest, App Intents, WidgetKit, Foundation Models, Vision, VisionKit, AVFoundation, PhotosUI, PDFKit, CloudKit, and the limited UIKit bridges.
- Verification that the final Xcode 27 Foundation Models SDK accepts the image-attachment, guided-generation, `OCRTool`, and `BarcodeReaderTool` usage exactly as authored.
- Hosted `PantrioTests`, including the in-memory SwiftData and StoreKitTest flows.
- Code signing and entitlement resolution for every target.
- iPhone and iPad simulator builds and physical-device camera runs.
- Native Mac build and keyboard/menu validation.
- App, widget, and share-extension embedding validation.
- Camera, Photos, Files, document scanner, notification, deep-link, and denial-state runtime flows.
- Scan a Space testing on supported and unsupported Apple Intelligence devices, including empty scenes, crowded shelves, overlap, low light, rotation, cancellation, memory pressure, and inaccurate model output.
- CloudKit schema generation, sync, fallback policy, and cross-device behavior.
- Widget timeline refresh and Lock Screen privacy behavior.
- App Intent registration and execution while the app is not running.
- Distribution archives and Xcode privacy reports.

Run the supplied Xcode validation script on a Mac:

```bash
./Scripts/validate-xcode.sh
```

It resolves dependencies, builds the shared `Pantrio` scheme for a generic iOS Simulator destination, builds for macOS, and runs the hosted tests on an iPhone 17 Pro simulator. Adjust that simulator destination if it is not installed locally.

## Known deliberate boundaries

Private CloudKit synchronization is configured. Cross-Apple-ID `CKShare` household sharing is not advertised as complete. A trustworthy implementation requires the developer’s real CloudKit container, participant lifecycle, migration policy, permissions, and signed multi-device testing.

Scan a Space is a suggestion workflow, not an exhaustive inventory detector. It does not mark unseen products consumed, infer hidden contents, infer saved dates or prices, or make food-safety decisions. Every selected candidate requires confirmation.

## Re-run portable validation

From the repository root:

```bash
./Scripts/validate-portable.sh
```

This reruns Swift syntax parsing, the 48 portable tests, property-list and StoreKit validation, Xcode project membership checks, and prohibited-pattern scanning.
