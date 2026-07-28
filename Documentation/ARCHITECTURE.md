# Pantrio Architecture

Pantrio uses a feature-first application structure with a local Swift package for reusable domain logic. The design keeps views small, keeps authoritative calculations away from the UI, and allows the app, widgets, App Intents, tests, and extensions to reuse the same rules.

## Targets

### Pantrio

The main multiplatform SwiftUI application for iPhone, iPad, and Mac. It contains the adaptive navigation shell, feature screens, Apple-framework adapters, StoreKit state, notification scheduling, and user-facing capture/import/review flows.

### PantrioWidgets

A multiplatform WidgetKit extension with Expiring Soon, Low Stock, Shopping Count, Spending This Month, and Quick Add widgets. Widget reads use immutable snapshots created by the shared data actor. Monetary content is not offered in Lock Screen families.

### PantrioReceiptShare

An iOS and iPadOS share extension that accepts one image or PDF. Its only responsibility is copying the selected file into the App Group receipt inbox. It does not OCR, parse, upload, or save a purchase. The main app performs review and confirmation.

### PantrioTests

Apple-platform integration tests using Swift Testing. The target covers SwiftData relationship/delete behavior, stable App Entity identity, receipt confirmation, visual-inventory persistence, and StoreKitTest entitlement transitions.

### PantrioCore

A local Swift package containing the domain model, SwiftData schema, calculations, receipt parser, visual-candidate normalization, import/export codecs, notification planning, entitlement rules, widget snapshots, and portable tests. It has no third-party dependencies.

## Dependency direction

```text
SwiftUI features ───────┐
App Intents ────────────┤
Widgets ────────────────┼──> PantrioCore
Share extension ────────┤
Apple integration tests ┘

PantrioCore does not import the app targets.
```

Apple-framework adapters stay at the edge:

- Vision and PDFKit prepare and recognize receipt content.
- Vision recognizes storage-photo text and barcodes.
- Foundation Models interprets labeled storage images into structured review candidates when available.
- VisionKit supplies document capture and live barcode capture.
- AVFoundation gates direct camera access at the moment it is needed.
- UserNotifications delivers one grouped daily summary.
- StoreKit 2 supplies products and verified entitlements.
- WidgetKit renders snapshots.
- App Intents exposes stable entities and actions.

## State ownership

Persistent truth lives in SwiftData. Feature state used only while presenting a workflow lives in small `@MainActor @Observable` types. Views use `@Query` for focused local collections and call focused mutation services for changes that create related records or enforce domain rules.

Examples:

- `ManualEntryDraft` owns temporary form values.
- `InventoryViewModel` owns search, filter, sort, presentation, and selection state.
- `BarcodeFlowModel` owns a one-code-at-a-time capture and confirmation state machine.
- `StorageScanFlowModel` owns selected photos, progress, review candidates, and completion state.
- `ReceiptProcessingModel` owns processing progress and hands a final draft to `ReceiptReviewState`.
- `StoreManager` owns verified StoreKit entitlement state.

No `ObservableObject`, `@Published`, legacy Combine architecture, or global mutable singleton model is used.

## Concurrency boundaries

Swift 6 strict concurrency is assumed.

- UI-facing observable state is main-actor isolated.
- `PantrioDataStore` is a SwiftData `@ModelActor` used by features, widgets, and App Intents.
- OCR, PDF rendering, image preparation, storage-photo analysis, receipt parsing, confidence scoring, backup encoding, and inbox file operations use async functions or actors away from the main actor where appropriate.
- `AppleStorageImageAnalyzer`, `VisionStorageEvidenceExtractor`, and `StorageScanImagePreparer` own no UI state and return `Sendable` values.
- Cross-actor values are immutable or independently owned `Sendable` snapshots rather than live SwiftData model instances.
- `Task` and async/await provide structured cancellation. `DispatchQueue` is not used.
- StoreKit transaction monitoring and long-running processing tasks are cancelled when their owning workflow ends.

## Data model boundaries

`FoodItem` is a reusable product identity. It stores knowledge such as the normalized name, brand, barcode, default category, default storage location, and default unit.

`InventoryBatch` is an owned quantity. It stores a snapshot of the name and category plus quantity, purchase date, saved date, storage location, pricing, status, and its relationship to the purchase that created it. Multiple batches may point to the same `FoodItem`, which allows two cartons of milk to retain independent dates and quantities.

`Purchase` is historical transaction data. `PurchaseLineItem` retains both raw receipt text and normalized values. A line can optionally create an `InventoryBatch` after review.

`WasteRecord` is an event-like record for consumed, discarded, spoiled, donated, and adjusted quantities. It retains descriptive snapshots so historical insights remain meaningful after live inventory changes. A confirmed downward visual reconciliation creates an `adjusted` record rather than misclassifying the quantity as consumed or spoiled.

Visual recognition drafts are not SwiftData models. `VisualFoodCandidate`, `RawVisualFoodCandidate`, `StorageScanAnalysis`, and `VisualInventoryImportCommand` are transient value types. This prevents incomplete or unreviewed model output from entering persistence.

## Delete rules

The schema intentionally avoids broad cascades that could erase history.

- Deleting a household cascades to data owned exclusively by that household.
- Deleting a `FoodItem` nullifies links from batches, shopping items, and purchase lines. Those records retain their snapshots.
- Deleting a `Purchase` cascades to its receipt line items but nullifies links from inventory batches.
- Deleting an inventory batch nullifies links from waste records so event history remains available.
- Deleting a `Store` nullifies purchase and shopping-list store relationships.

These behaviors are covered by Swift Testing in the Apple integration test target.

## Money

`Decimal` is authoritative for prices, totals, discounts, taxes, inventory value, waste value, and spending aggregation. Formatting uses Swift’s typed `FormatStyle` APIs. A conversion to `Double` occurs only at the Swift Charts rendering boundary; chart values are never written back as financial truth.

## Storage-photo data flow

```text
Camera / Photos / Files
          │
          ▼
StorageScanImagePreparer actor
          │
          ▼
VisionStorageEvidenceExtractor actor
  OCR + machine-readable codes
          │
          ├──────── Foundation Models available ────────┐
          │                                              ▼
          │                                  AppleStorageImageAnalyzer
          │                                  structured visible candidates
          │                                  OCRTool + BarcodeReaderTool
          │                                              │
          └────────────────── fallback / evidence ───────┘
                                 │
                                 ▼
                 StorageScanCandidateNormalizer
                 local matching + conservative merge
                                 │
                                 ▼
                  StorageScanFlowModel review UI
                                 │ user confirms each item
                                 ▼
                    StorageScanInventoryWriter
                                 │
                                 ▼
                    PantrioDataStore @ModelActor
                     FoodItem reuse or creation
                    separate InventoryBatch default
                  optional one-batch reconciliation
```

The analyzer cannot directly mutate SwiftData. Photos and OCR evidence are transient. Persistence receives only reviewed import commands.

Overlapping photographs are deduplicated conservatively: matching observations use the maximum supported visible count rather than summing every photograph. Existing inventory is replaced only when the user selects reconciliation and exactly one active matching batch is safe to target.

See `STORAGE_SCAN.md`.

## Receipt data flow

```text
Camera / Photos / Files / Share Inbox
                │
                ▼
       ReceiptImagePreparer actor
                │
                ▼
         VisionReceiptOCR actor
                │
                ▼
       ReceiptParser + confidence
                │
                ▼
        ReceiptReviewState (UI)
                │ user confirms
                ▼
        ReceiptPurchaseWriter
                │
                ├── Purchase + line items
                └── selected inventory batches
```

OCR output is never persisted as a completed transaction without review.

## Extension points

### Product lookup

`ProductLookupService` allows a future external barcode provider. The included implementation searches the local SwiftData product catalog only. A network implementation should return a draft with source attribution and must preserve manual confirmation.

### Visual recognition

`StorageImageAnalyzing` isolates the visual-analysis provider from capture, review, and persistence. Future implementations can add a custom Core ML product detector, an opt-in external service, or Vision tap-to-segment without rewriting the review and import layers. New providers must preserve local-first defaults, uncertainty, and explicit confirmation.

### Receipt parsing

The parser is divided into price parsing, line classification, metadata extraction, name normalization, and confidence scoring. Future store-specific parsers can run before or after the generic parser without changing receipt capture or review UI.

### Household sharing

The schema includes stable household and sharing metadata. Real multi-user sharing should be implemented using a tested CloudKit sharing lifecycle, participant permissions, and accepted-share routing. The current project does not present a fake local toggle as true sharing.

### Data export

Backup models are versioned and separate from SwiftData model types. Future schema versions can add migration steps without changing the CSV exporters or SwiftData objects directly.
