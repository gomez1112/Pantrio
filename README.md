# Pantrio

Pantrio is a local-first grocery inventory, shopping, expiration, receipt, and spending app for iPhone, iPad, and Mac. It is built around three household questions:

1. What food do I currently have?
2. What am I likely to run out of or waste?
3. How much am I spending on groceries?

The first release deliberately excludes recipes, nutrition and calorie tracking, social features, and AI meal planning. Its focus is fast entry, dependable inventory batches, review-first imports, expiration organization, shopping, and clear grocery-spending insights.

## Requirements

- iOS 27.0 or later
- iPadOS 27.0 or later
- macOS 27.0 or later
- Xcode 27 or another Xcode release containing the iOS 27 and macOS 27 SDKs
- Swift 6.3 or later
- An Apple Developer team for App Groups, iCloud/CloudKit, widgets, App Intents, notifications, camera access, and the receipt share extension

The project enables complete strict-concurrency checking and uses SwiftUI, SwiftData, Swift Charts, Observation with `@Observable`, StoreKit 2, App Intents, WidgetKit, Vision, VisionKit, AVFoundation, PhotosUI, Foundation Models, PDFKit, CloudKit, and Swift Testing. It has no third-party dependencies.

## Open and configure the project

1. Open `Pantrio.xcodeproj`.
2. Select the shared `Pantrio` scheme and choose an iPhone, iPad, or Mac destination.
3. Select your development team for all four targets.
4. Replace the example identifiers throughout the project:
   - `com.example.Pantrio`
   - `group.com.example.Pantrio`
   - `iCloud.com.example.Pantrio`
   - `com.example.Pantrio.pro.annual`
   - `com.example.Pantrio.pro.lifetime`
5. Keep the values aligned in:
   - `Pantrio.xcodeproj/project.pbxproj`
   - `Packages/PantrioCore/Sources/PantrioCore/Configuration/PantrioIdentifiers.swift`
   - App, widget, and share-extension entitlements
   - `PantrioApp/Resources/Info.plist`
   - `Configuration/Pantrio.storekit`
6. Create the matching App Group and iCloud container in Certificates, Identifiers & Profiles, then enable the required capabilities on the app and extensions.
7. Add `-seed-sample-data` to the app scheme’s launch arguments to seed an empty store with preview-quality demonstration data.
8. Keep `Configuration/Pantrio.storekit` selected as the scheme’s StoreKit configuration during local purchase testing.

The SwiftData container first attempts a private CloudKit-backed App Group store. When that configuration cannot initialize, such as before developer capabilities are configured, the app opens a local App Group store and exposes the fallback state in Settings rather than claiming iCloud sync is active.

When adding or removing source files, update target membership in Xcode. The delivered project already contains every supplied source file in the appropriate target.

## Build and launch from the command line

`Scripts/build-and-launch.sh` is the small local `Build` action entry point. It boots an
iPhone simulator, builds with Apple's `xcodebuild`, installs and launches the app with
`simctl`, then saves a launch screenshot. From the repository root, run:

```bash
./Scripts/build-and-launch.sh
```

The defaults are the shared `Pantrio` scheme, the `iPhone 17 Pro` simulator, bundle ID
`com.example.Pantrio`, and repository-local `DerivedData`. Override them without editing
the script when your local setup differs:

```bash
SIMULATOR_NAME="iPad Pro 13-inch (M5)" \
BUNDLE_ID="com.yourcompany.Pantrio" \
./Scripts/build-and-launch.sh -seed-sample-data
```

The script's exact build and runtime sequence is:

```bash
xcrun simctl boot <simulator-udid>
xcrun simctl bootstatus <simulator-udid> -b
xcodebuild -project Pantrio.xcodeproj -scheme Pantrio \
  -destination "platform=iOS Simulator,id=<simulator-udid>" \
  -derivedDataPath DerivedData CODE_SIGNING_ALLOWED=NO build
xcrun simctl install <simulator-udid> \
  DerivedData/Build/Products/Debug-iphonesimulator/Pantrio.app
xcrun simctl launch --terminate-running-process <simulator-udid> \
  com.example.Pantrio
xcrun simctl io <simulator-udid> screenshot \
  ValidationResults/pantrio-launch.png
```

Any arguments after the script name are forwarded as app launch arguments. Set
`SCREENSHOT_PATH`, `DERIVED_DATA`, or `SCHEME` to override those defaults as needed.

## Targets and scheme

The project contains four native targets and one shared multiplatform scheme:

- `Pantrio`: iOS, iPadOS, and native macOS SwiftUI application
- `PantrioWidgets`: iOS, iPadOS, and macOS WidgetKit extension
- `PantrioReceiptShare`: iOS and iPadOS receipt share extension
- `PantrioTests`: hosted Apple-platform Swift Testing integration target

The app embeds the applicable widget extension on every platform and the receipt share extension on iOS and iPadOS.

## Repository structure

```text
Pantrio/
├── Pantrio.xcodeproj/
├── PantrioApp/
│   ├── App/                       # entry point, navigation, routing, Mac commands
│   ├── AppIntents/                # stable AppEntity types, queries, and intents
│   ├── Features/
│   │   ├── Home/
│   │   ├── Inventory/
│   │   ├── ManualEntry/
│   │   ├── Shopping/
│   │   ├── Purchases/
│   │   ├── Insights/
│   │   ├── Barcode/
│   │   ├── StorageScan/           # fridge, freezer, pantry, and shelf photo review
│   │   ├── Receipt/
│   │   ├── Store/
│   │   └── Settings/
│   ├── Services/                  # notifications, export, and Apple-framework adapters
│   ├── Shared/                    # focused UI components and preview support
│   └── Resources/
├── PantrioWidgets/
├── PantrioReceiptShare/
├── PantrioTests/
├── Packages/PantrioCore/
│   ├── Sources/PantrioCore/       # domain rules, models, persistence, parsing, export
│   └── Tests/PantrioCoreTests/    # portable Swift Testing suites
├── Configuration/Pantrio.storekit
├── Documentation/
├── Scripts/
└── VALIDATION.md
```

## Architecture

The app is organized by feature. Cross-feature domain and persistence code lives in the local `PantrioCore` package. Dependency flow is one-way:

```text
SwiftUI features / widgets / App Intents
                  ↓
       PantrioCore public APIs
                  ↓
Domain rules → snapshots → SwiftData model actor
```

Important boundaries:

- SwiftData models are persistence-focused and use raw-value-backed enums.
- `FoodItem` is the reusable product identity. `InventoryBatch` is a specific owned quantity with its own dates, prices, status, and purchase relationship.
- Immutable `Sendable` snapshots cross actor boundaries and feed calculations, widgets, App Intents, exports, charts, barcode matching, and visual-product matching.
- `PantrioDataStore` is a `@ModelActor`; its operations are separated into focused query, inventory, shopping, receipt, visual-import, archive, and helper extensions.
- Feature UI state uses small `@MainActor @Observable` models.
- Receipt and storage-photo preparation, Vision recognition, parsing, model inference, normalization, and confidence work execute away from the main actor. Only final review values move into UI state.
- Money is authoritative as `Decimal`. `Double` is limited to UI/chart coordinates and confidence values where Apple APIs require it.
- UIKit appears only where Apple has no practical SwiftUI-native equivalent: document scanning, direct camera still capture, and the share-extension principal view controller.

See `Documentation/ARCHITECTURE.md` for the full data, concurrency, and deletion model.

## SwiftData schema

The schema contains:

- `Household`
- `FoodItem`
- `InventoryBatch`
- `ShoppingListItem`
- `Purchase`
- `PurchaseLineItem`
- `Store`
- `WasteRecord`
- `BarcodeScanRecord`

Historical data is protected. Deleting a known food identity nullifies historical references instead of cascading through purchase history. Deleting a purchase removes its line items but retains inventory batches by nullifying their purchase links. Consumption, discard, spoilage, donation, and quantity-adjustment records retain useful snapshots even when related live inventory changes later.

Two cartons of the same milk are one reusable `FoodItem` and two independent `InventoryBatch` records, so each carton can have a different purchase date, saved date, quantity, price, and status.

## Inventory entry

### Manual entry

Quick Add can save an item with only a name. Detailed entry supports brand, barcode, quantity, unit, category, storage location, purchase date, Best By/Use By/User Estimate date, price, store, photo, low-stock threshold, and notes. The forms offer recent known products, sensible quantity/unit suggestions, remembered storage location, keyboard submission, and duplicate-batch actions.

### Barcode entry

The barcode feature requests camera permission only when the camera is chosen. On supported iPhone and iPad devices it scans UPC-A, UPC-E, EAN-8, and EAN-13 through VisionKit and normalizes UPC-A’s EAN-13 representation. Mac and unavailable-camera states provide manual entry.

Scans first query local known products. Known products prefill confirmation; unknown products require user confirmation before the barcode is saved. Repeated scanning is supported for putting away multiple purchases. `ProductLookupService` is the protocol seam for a future optional external catalog; the included implementation is local-only and performs no network request.

### Scan a Space

“Scan a Space” creates a review draft from photos of a refrigerator, freezer, pantry, counter, or individual shelf. It is available from Home, Inventory, the Mac Inventory menu, App Shortcuts, deep links, and the Quick Add widget.

The workflow is deliberately conservative:

1. Choose the storage location.
2. Capture or select up to eight overview, shelf, door, or drawer photos.
3. Resize and orient images away from the main actor.
4. Extract visible text and machine-readable codes with Vision.
5. When Foundation Models image understanding is available, request structured visible-food candidates and allow the model to call Vision’s OCR and barcode tools.
6. Match candidates against the household’s local `FoodItem` catalog.
7. Merge likely duplicate observations across overlapping photos using the highest supported visible count, never by blindly summing every photograph.
8. Require explicit review of every selected candidate.
9. Save confirmed candidates as separate inventory batches, or replace the quantity of one unambiguous existing batch when the user explicitly chooses reconciliation.

The feature does not claim to capture every item. It cannot see hidden products, closed drawers, backward labels, opaque containers, or reliable saved dates. It does not infer prices, expiration dates, unseen quantities, or food-safety conclusions. The review screen supports editing, excluding, duplicating, merging, adding missed products manually, and supplying dates or notes.

On devices where Foundation Models image understanding is unavailable or fails for a photo, the workflow remains usable with Vision OCR, Vision barcode evidence, local product matching, and manual review. Storage-scan photographs and recognition evidence are transient and are discarded after completion or restart; only user-confirmed inventory data is persisted.

See `Documentation/STORAGE_SCAN.md` for the recognition pipeline, concurrency boundaries, privacy behavior, and extension points.

### Receipt import

Receipts can be captured with VisionKit, selected from Photos, imported as an image or PDF from Files, or passed through the iOS share extension. The extension places the selected file in an App Group inbox; the main app performs all OCR and review.

The staged pipeline is:

1. Image or PDF preparation
2. Vision text recognition
3. Store/date/totals metadata extraction
4. Line-item detection
5. Decimal price parsing
6. Product-name normalization
7. Confidence scoring
8. Mandatory user review

The review screen lets the user edit, merge, remove, and categorize lines; distinguish discounts; mark fields reviewed; choose which lines create inventory; and supply storage, quantity, saved date, and low-stock information. Low-confidence fields remain visibly marked. Nothing is persisted as a purchase until confirmation.

The parser includes realistic coverage for regular item lines, `2 @ 3.50 7.00`, weighted produce such as `BANANAS 1.82 lb 1.27`, discounts, coupons, negative values, wrapped names, totals, and common `0/O/1/I` OCR confusion. It intentionally does not claim perfect recognition.

Original receipt images and PDFs are retained only when the user leaves retention enabled. Otherwise Pantrio stores the confirmed structured purchase and recognized text without the original document.

## Main experience

On iPhone, Pantrio uses Home, Inventory, Shopping, Insights, and Settings tabs. On iPad and Mac, it uses sidebar/detail navigation. Mac additionally emphasizes tables, selection, batch commands, menu commands, keyboard shortcuts, visual and receipt review, and export.

Home summarizes active inventory, use-soon and passed-date items, low stock, inventory value, current-month spending, possible waste value, and quick actions for manual entry, barcode capture, space scanning, receipt import, and shopping.

Inventory supports storage grouping, search, smart filters, sort choices, list/grid presentation, a Mac table, selection, bulk location moves, consumption/discard records, quantity adjustments, duplication, space scanning, and shopping-list creation.

Shopping supports grouping by category or store, reorder, completion, estimated totals, low-stock and repeat-purchase suggestions, checkout review, consolidated purchase creation, and optional inventory batches.

Insights uses Swift Charts for weekly and monthly spending, category and store totals, waste over time, purchased/consumed/discarded comparisons, frequent purchases, commonly wasted items, time-to-consumption, and estimated savings. Charts include text summaries and selectable values so meaning is not conveyed by color alone.

## Saved dates, stock, and notifications

Pantrio distinguishes Best By, Use By, and User Estimate dates. A passed saved date does not automatically change an item to spoiled or discarded. The interface uses organizational language and explains that saved dates are not food-safety guarantees.

Notification scheduling produces one daily household summary rather than one alert per item. Reminders use the household lead time, group multiple items, and ask the user to review food. Optional low-stock thresholds can generate shopping suggestions without silently adding items.

## App Intents

The App Intents layer uses UUID-backed stable entities and actor-isolated SwiftData queries. Included actions cover:

- Add an item to pantry, refrigerator, or freezer
- Record a priced grocery item
- Add an item to the shopping list
- Mark an inventory batch consumed or finished
- Find items with upcoming saved dates
- List items in a storage location
- Open barcode scanning
- Open space scanning
- Open receipt scanning

The app shortcut phrases include natural examples such as “Add milk to my refrigerator,” “Add bananas to my shopping list,” “Scan my pantry,” and “What is expiring this week?”

## Widgets

WidgetKit provides:

- Expiring Soon
- Low Stock
- Shopping Count
- Spending This Month
- Quick Add, including a Scan a Space deep link

Lock Screen accessory families do not reveal spending amounts. Home Screen spending is marked privacy-sensitive, and Pro-only widget state is represented without exposing purchase information.

## StoreKit 2 and freemium limits

`Configuration/Pantrio.storekit` defines:

- `com.example.Pantrio.pro.annual`: annual auto-renewable subscription
- `com.example.Pantrio.pro.lifetime`: non-consumable lifetime purchase

The free tier supports manual entry, up to 40 active inventory batches, a basic shopping list, three confirmed receipt imports per calendar month, the most recent 20 barcode-history records, and basic saved-date reminders. Saved products and inventory are never deleted merely because a history limit is reached.

Pro unlocks unlimited active inventory and receipt processing, full insights, advanced widgets, export, full purchase history, smart low-stock suggestions, and Mac power-user tools. Scan a Space follows the same inventory-limit enforcement as every other inventory-entry path. The paywall appears only at relevant value moments, supports restore purchases, and contains no countdowns, fake discounts, preselected consent, or obstructive cancellation language.

`StoreManager` loads products, observes verified transaction updates, finishes verified transactions, restores through App Store sync, and derives access from current verified entitlements.

See `Documentation/STOREKIT.md` for local and App Store Connect setup.

## CloudKit and household sharing

The default store is configured for the user’s private CloudKit database and an App Group shared by the app, widgets, App Intents, and receipt share extension. The application does not require a Pantrio account.

Automatic private-database sync is implemented. True cross-Apple-ID household sharing is intentionally not presented as complete: a reliable production implementation requires a real CloudKit container, custom-zone and share lifecycle decisions, participant acceptance, permissions, migration, and signed-device testing. The schema contains stable household-sharing metadata and the codebase documents the integration seam, but the product must not advertise household sharing until that `CKShare` workflow is completed and tested.

See `Documentation/CLOUDKIT.md`.

## Privacy

Pantrio has no developer-operated account or backend in this project. Receipt OCR, storage-photo analysis, and barcode matching are local. Grocery data remains in SwiftData and, when configured and available, the user’s private iCloud container. No receipt image, storage-scan photo, barcode value, or grocery record is uploaded to an external grocery or analytics service in the MVP.

Storage-scan photos are temporary workflow inputs and are not written into the persistent database. Product photos intentionally selected in manual entry and retained receipt documents are separate user-controlled data. The Settings privacy screen explains local storage, iCloud sync, image retention, export, deletion, and the effect of removing data.

Privacy manifests are included for the app, widget, and share extension. Before distribution, generate Xcode’s privacy report and make App Store Connect disclosures match the final binary and any services added later.

See `Documentation/PRIVACY.md`.

## Tests and validation

Portable domain tests run from Terminal:

```bash
cd Packages/PantrioCore
swift test --parallel
```

The full portable repository validation pass is:

```bash
./Scripts/validate-portable.sh
```

On a Mac with Xcode 27 and the requested SDKs, run:

```bash
./Scripts/validate-xcode.sh
```

The Swift Testing suites cover Decimal calculations, purchase totals, inventory quantity changes, spending and waste aggregation, saved-date grouping, low-stock logic, DST and calendar edges, barcode normalization, duplicate detection, visual-candidate normalization and deduplication, safe inventory reconciliation, receipt parsing, confidence scoring, notification grouping, entitlement limits, App Group receipt-inbox I/O, SwiftData relationships and deletion behavior, App Entity identity, receipt confirmation, storage-photo persistence, and StoreKit Test entitlement flows. No XCTest case classes are used.

`VALIDATION.md` records what was verified in the artifact-generation environment and separates portable validation from checks that require Xcode 27 and Apple SDKs.

## Preview and sample data

Every major feature includes a preview or preview-support path. `PreviewSupport` creates an in-memory SwiftData container and seeds representative inventory, shopping, purchases, waste records, saved dates, and prices. Storage-scan capture, processing, review, and completion screens include deterministic preview states that do not require a camera or model session.

`-seed-sample-data` uses the same production-safe seeding entry point only when the selected household is empty.

## Build sequence represented in the project

- Phase 1: models, sample data, adaptive shell, manual entry, inventory browse/edit
- Phase 2: shopping, purchases, Decimal calculations, spending aggregation, Charts
- Phase 3: barcode permission, capture, local matching, confirmation, repeated scans
- Phase 3B: storage-space photo capture, Vision evidence, Foundation Models interpretation, review, and safe import
- Phase 4: receipt capture/import, OCR, parsing, confidence, review, confirmation, share inbox
- Phase 5: grouped notifications, widgets, App Intents, private CloudKit-backed sync
- Phase 6: StoreKit 2, value-based paywall, accessibility, performance boundaries, tests, documentation

Each phase remains separated by feature and domain boundaries instead of being placed in one monolithic view or manager.

## Before shipping

Replace example identifiers and product IDs; assign the real team; configure the App Group, CloudKit container, push/iCloud capabilities, and App Store Connect products; deploy the CloudKit development schema and promote it to production; validate iCloud-off and account-change behavior; test camera, Photos, Files, Apple Intelligence, and notification denial/unavailability states; test storage photos with crowded shelves, overlapping photos, low light, rotated images, partial labels, empty shelves, and unsupported devices; test large and malformed receipt files; validate a representative receipt corpus while keeping review mandatory; run VoiceOver, Dynamic Type, keyboard-only Mac, right-to-left, reduced-motion, low-storage, and performance testing; archive every target; generate the privacy report; and replace placeholder support/privacy destinations with final URLs.

Do not market cross-account household sharing until the documented `CKShare` flow has been implemented and validated with real participants. Do not market Scan a Space as exhaustive inventory capture: it creates conservative suggestions from visible evidence and always requires confirmation.
