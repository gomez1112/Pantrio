# Privacy Design

Pantrio is designed to work without a developer-operated account, analytics SDK, advertising SDK, or external grocery database. The MVP processes grocery data locally and may synchronize confirmed records through the user’s iCloud account when CloudKit-backed SwiftData is available.

## Data Pantrio stores

Depending on which features the user chooses, Pantrio can store:

- Household name and preferences.
- Product names, brands, barcodes, categories, units, storage locations, intentionally selected product photos, notes, and shelf-life estimates.
- Inventory quantities, purchase dates, saved dates, opened dates, prices, status, and low-stock thresholds.
- Shopping-list items and target stores.
- Purchases, receipt line items, taxes, discounts, totals, raw OCR text, and review state.
- Receipt source images or PDFs only when the user chooses to retain them.
- Stores and optional addresses or notes.
- Consumption, discard, spoilage, donation, and adjustment records.
- Limited barcode scan history and free-tier usage counts.
- StoreKit entitlement information supplied by Apple.

Storage-space scan photos, generated candidates, and Vision evidence are temporary workflow inputs. They are not inserted into the SwiftData store.

## Where data lives

The main database is a SwiftData store. The production configuration attempts to use the user’s private CloudKit database and an App Group local store shared by Pantrio’s own targets. If CloudKit initialization is unavailable, Pantrio remains usable with a local store and explains the current mode in Settings.

Pantrio does not upload receipt images, storage-scan photographs, OCR text, barcode values, grocery history, or spending data to a developer server in the MVP.

## Storage-photo processing

Scan a Space can accept camera images, Photos selections, or image files. The feature uses Apple frameworks on the device:

- Vision reads visible text and machine-readable codes.
- Foundation Models may interpret labeled images into structured visible-food suggestions when the system model is available.
- Local matching compares suggestions with the household’s existing `FoodItem` records.

The workflow is review-first. Pantrio does not persist a generated candidate until the user selects it, edits it as needed, and marks it reviewed.

Storage-scan photos and extracted evidence are held only for the active workflow. They are cleared after a successful import, cancellation, or restart and are not synchronized through CloudKit. Only confirmed product and inventory fields are persisted. This is separate from a product photo the user intentionally chooses to retain during manual entry.

The initial implementation does not call an external vision service or grocery catalog. Any future remote provider must be opt-in, clearly disclosed before use, covered by an updated privacy manifest and App Store privacy answers, and must not silently replace local processing.

## Receipt processing

Receipt capture and OCR use Apple frameworks on the device. The user must review detected fields before Pantrio creates a purchase.

The user controls source-document retention:

- **Structured data only:** Pantrio stores the confirmed transaction and recognized text but does not retain the source image or PDF after the workflow completes.
- **Keep original receipt:** Pantrio stores the source document using SwiftData external storage in addition to the confirmed transaction.

A receipt received through the share extension is copied into the App Group inbox. It remains there only until the main app imports or removes it. The share extension does not run OCR or contact a server.

## Barcode processing

Barcode capture uses Apple camera and Vision/VisionKit capabilities. The included product lookup checks only the local product catalog. Unknown products require manual confirmation. A future network lookup provider must be opt-in, documented, and reflected in the privacy manifest and App Store privacy answers before release.

## Photos, camera, and Files permissions

Pantrio asks for camera access only when the user starts a camera-based barcode, space, or receipt workflow. Photo-library selection uses the system picker. Files imports use the system document picker. Permission denial does not block manual inventory entry.

Permission descriptions must remain accurate as the shipped feature set changes. Before release, test denied, restricted, unavailable-camera, and limited-library states on physical devices.

## Widgets and Lock Screen

Widgets access the shared local store and render small snapshots. The spending widget is not offered in Lock Screen families and marks its monetary content privacy-sensitive. Other Lock Screen widgets avoid revealing purchase totals.

Users should still be told that Home Screen widgets may be visible to anyone who can see the device screen.

## App Intents and Siri

App Intents use stable identifiers and the shared local store. Spoken requests may be processed according to the user’s Apple device and Siri settings. Pantrio does not receive a separate transcript on a developer server.

## StoreKit

Purchases are processed by Apple. Pantrio reads verified current entitlements and transaction updates through StoreKit 2. It does not store payment-card details.

## Notifications

Expiration notifications are local notifications. Pantrio schedules one supportive daily summary when several items need review rather than exposing each item in a burst of alerts. Users can disable notifications at any time in Pantrio or system settings.

## Export and deletion

Pantrio includes structured backup and CSV export. Exports may contain sensitive household purchase information and should be treated like financial documents.

Users can delete individual records through the app. A production release should include a clearly labeled full-household deletion action that explains whether synchronized copies will also be removed from iCloud. Deleting the app removes the installation’s local container; iCloud retention follows Apple’s synchronization behavior and the user’s iCloud state.

## Privacy manifest and App Store answers

The included `PrivacyInfo.xcprivacy` is a starting manifest for this source tree. Before distribution:

1. Archive the final binary.
2. Generate Xcode’s privacy report.
3. Review every framework and target.
4. Confirm required-reason API declarations.
5. Match App Store Connect privacy answers to the final shipped behavior.
6. Reassess the manifest whenever networking, analytics, crash reporting, product lookup, support tooling, or remote image processing is added.

Do not state “no data collected” merely because the developer has no server; App Store terminology and on-device or iCloud behavior must be reviewed against Apple’s current definitions at submission time.
