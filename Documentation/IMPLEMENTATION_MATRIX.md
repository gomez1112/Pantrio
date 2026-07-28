# Pantrio Implementation Matrix

This matrix identifies the primary implementation location for the requested first-public-version capabilities.

| Area | Implementation | Primary locations |
|---|---|---|
| Multiplatform shell | Five iPhone tabs; sidebar/detail on iPad and Mac; shared routing and sheets | `PantrioApp/App` |
| SwiftData schema | Household, reusable food identity, independent inventory batches, shopping, purchases, lines, stores, events, usage, barcode history | `Packages/PantrioCore/Sources/PantrioCore/Persistence` |
| Cloud-backed local-first store | Private CloudKit store with visible local fallback and a blocking recovery state if durable storage fails | `PantrioModelContainer.swift`, `PantrioApp.swift`, `BootstrapView.swift` |
| Seed and previews | Repeatable sample household, products, batches, shopping, purchases, and waste records | `Seed/SampleDataSeeder.swift`, `Shared/Preview` |
| Manual entry | Quick/detailed forms, recent products, defaults, image, dates, barcode, price, store, notes, thresholds | `Features/ManualEntry` |
| Inventory | Search, reusable filters, storage grouping, list/grid/table modes, sorting, bulk actions, quantity mutation, consume/discard/move/duplicate/list handoff | `Features/Inventory` |
| Shopping | Category/store grouping, reorder, completion, totals, low-stock and frequent-purchase suggestions, purchase conversion | `Features/Shopping` |
| Purchases | Manual and receipt transactions, line items, history, detail, preserved inventory links | `Features/Purchases`, `Persistence/Purchase*.swift` |
| Insights | Spending, category, store, waste, outcome, frequency, average consumption time, savings; accessible chart summaries and selections | `Features/Insights`, `Insights/SpendingAggregator.swift` |
| Barcode | Permission-on-use, one-code capture, UPC/EAN normalization, local lookup protocol, confirmation, repeat mode, manual fallback | `Features/Barcode`, `Barcode` core folder |
| Visual storage scan | Up to eight camera/Photos/Files images, Vision OCR/barcodes, Foundation Models structured interpretation when available, Vision-only fallback, local matching, conservative overlap deduplication, mandatory review, safe batch reconciliation | `Features/StorageScan`, `StorageScan` core folder, `PantrioDataStore+StorageScan.swift` |
| Scan a Space | Guided multi-photo capture; local image preparation; Vision OCR/barcodes; optional Foundation Models image understanding; conservative cross-photo deduplication; editable confidence-aware review; explicit batch reconciliation; transient photos | `Features/StorageScan`, `StorageScan` core folder, `Persistence/PantrioDataStore+StorageScan.swift` |
| Receipt import | Document camera, Photos, Files, PDF, share inbox, preparation, Vision OCR, parsing, progress, mandatory review, confidence, save | `Features/Receipt`, `Receipt` core folder, `PantrioReceiptShare` |
| Saved-date behavior | Best By, Use By, and User Estimate; use-soon grouping without automatic spoilage claims | `ExpirationRules.swift`, inventory/home views |
| Notifications | One supportive daily summary with configurable lead time and delivery hour | `ExpirationNotificationService.swift`, `NotificationPlanner.swift` |
| App Intents | Stable entities and queries; inventory, shopping, consumption, expiration, location lookup, barcode/space/receipt scanner deep links | `PantrioApp/AppIntents` |
| Widgets | Expiring, low stock, shopping count, monthly spending, quick actions including Scan a Space; spending omitted from Lock Screen families | `PantrioWidgets` |
| StoreKit 2 | Annual/lifetime products, verified entitlement observer, restore, ethical paywall, workflow limits | `Features/Store`, `Configuration/Pantrio.storekit` |
| Privacy/export | Local OCR/lookup and visual analysis, transient storage photos, receipt-retention choice, structured backup, CSV export, privacy manifest and in-app explanation | `Features/Settings`, `Services/PantrioBackupService.swift`, `Documentation/PRIVACY.md` |
| Tests | Portable rules/parsing/aggregation/visual-matching tests plus SwiftData, visual-import, App Entity, and StoreKitTest target suites | `Packages/PantrioCore/Tests`, `PantrioTests` |
| Validation | Portable and Xcode-specific scripts with explicit environment limitations | `Scripts`, `VALIDATION.md` |

## Deliberately excluded from version one

Recipes, nutrition or calorie tracking, social features, developer-hosted grocery data, and AI meal planning are not present.

## Developer-account integration boundary

Cross-device synchronization in one user's private iCloud database is configured. Multi-user household sharing through `CKShare` remains a documented production integration boundary because it cannot be safely finalized without the owner's real CloudKit container, schema, participant lifecycle, and signed-device tests.
