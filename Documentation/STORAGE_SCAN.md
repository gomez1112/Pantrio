# Scan a Space

Scan a Space is Pantrio's review-first visual inventory workflow. It helps a household create an inventory draft from photographs of a refrigerator, freezer, pantry, counter, or individual shelf. It does not claim to capture every item and never changes inventory without explicit confirmation.

## User flow

1. Choose the storage location.
2. Take or select up to eight images.
3. Follow the capture guidance: one overview, then closer shelf, door, or drawer images.
4. Pantrio prepares the images and extracts visible label text and barcodes.
5. On an eligible device, Pantrio also asks Apple's on-device Foundation Models framework for structured visible-food candidates.
6. Pantrio normalizes names, matches the local product catalog, and merges likely duplicates across photographs.
7. The user reviews every selected candidate, including its name, quantity, unit, category, location, date, and inventory action.
8. Confirmed candidates are imported through the SwiftData model actor.
9. Source photographs and temporary recognition evidence are cleared.

The workflow accepts camera images on iPhone and iPad, Photos selections, and image files from Files. Mac uses Photos and Files rather than pretending a camera is available.

## Capture guidance

A single wide photograph is rarely sufficient. The capture screen recommends:

- One overview to establish context.
- One closer image per shelf.
- Separate door or drawer photographs.
- Labels facing the camera when practical.
- Avoiding severe glare, motion blur, and near-identical duplicate images.

Items behind other products, inside opaque containers, or outside the frame cannot be reliably inventoried. Pantrio communicates this limitation before analysis and again during review.

## Analysis modes

### On-device visual understanding

When `SystemLanguageModel.default` is available, `AppleStorageImageAnalyzer` creates an actor-owned `LanguageModelSession`. The session receives one prepared image at a time as an attachment and uses guided generation to return a typed `GeneratedStorageScene`. `OCRTool` and `BarcodeReaderTool` are provided to the session, while independently extracted Vision evidence is included as untrusted supporting context.

The instructions are intentionally conservative. They prohibit hidden-item inference, package-content inference, prices, purchase dates, expiration dates, and invented brands. The model may return only food or beverages clearly supported by the image, with a visible package count and uncertainty note.

### Vision-only fallback

When Foundation Models is unavailable, disabled, not ready, unsupported by the device, or fails for a particular photo, the workflow remains usable. `VisionOnlyStorageImageAnalyzer` extracts label text and barcodes, then matches that evidence against products already stored locally. A mixed run may use semantic analysis for some photographs and Vision-only evidence for others.

The UI reports the active recognition mode. It does not imply that enabling Apple Intelligence is required for basic photo review.

## Review and confidence

`VisualFoodCandidate` is a value-type draft, not a SwiftData model. It includes:

- Proposed product name and brand.
- Normalized barcode when supported by evidence.
- Visible quantity and unit.
- Food category and selected storage location.
- Confidence and uncertainty text.
- Source-photo identifiers and recognized text.
- Local `FoodItem` match.
- A possible existing active batch match.
- Selection, review, and import action state.
- Optional date and note entered by the user.

Every selected candidate must be marked reviewed before it can be imported. Low confidence, estimated quantities, overlapping-photo matches, empty names, and existing-inventory reconciliation are called out explicitly. The editor never treats a generated confidence label as factual certainty.

## Cross-photo deduplication

A product can appear in an overview and again in a close-up. `StorageScanCandidateNormalizer` merges strong barcode matches first and normalized name/brand matches second. It combines source-photo identifiers and recognition evidence but keeps the largest supported visible quantity rather than summing quantities from overlapping images.

Merged candidates are marked estimated and require review. This favors undercounting over accidental duplicate inventory.

## Existing inventory reconciliation

After analysis, `StorageScanInventoryReconciler` compares candidates with active inventory snapshots.

- If no active matching batch exists, the default action is to create a separate batch.
- If exactly one active matching batch exists in the same location and unit, Pantrio may offer to replace that batch's tracked quantity.
- If multiple dated batches exist, Pantrio does not choose among them or collapse them. The candidate remains a separate-batch action unless the user edits it elsewhere.
- A photograph's failure to show an existing item never marks that item consumed, discarded, or missing.

The persistence layer preflights all replacement targets before mutation. Missing, inactive, or duplicate replacement targets fail without changing inventory.

## Persistence

`StorageScanInventoryWriter` converts only confirmed candidates into `VisualInventoryImportCommand` values. `PantrioDataStore.importVisualInventory` runs on the SwiftData model actor and:

- Validates names and positive Decimal quantities.
- Reuses an explicitly matched or strongly duplicate `FoodItem`.
- Adds a newly confirmed barcode to a known item when appropriate.
- Creates a reusable `FoodItem` only when no safe local match exists.
- Creates a separate `InventoryBatch` by default.
- Replaces one active batch quantity only when the user confirmed that action.
- Preserves independent dated batches.
- Saves once after the complete command set passes preflight.

No price is invented from a storage photograph. Dates remain unset unless the user supplies them.

## Privacy

Storage photos exist only in the workflow's transient state. They are not inserted into SwiftData, stored in the App Group inbox, synchronized through CloudKit, retained with a `FoodItem`, or included in backup/export. Temporary OCR and barcode evidence follows the same lifecycle. Confirmed product and inventory records follow Pantrio's normal local-first and optional private-iCloud behavior.

No photo or grocery data is sent to a developer-operated server or external product database in this implementation.

## Accessibility and platform behavior

The capture view identifies the storage location, recognition mode, photo count, privacy behavior, and each removable image. Review rows expose confidence, quantity estimation, uncertainty, selection, and import action. iPad and Mac use a two-column review interface when space permits; iPhone uses navigation-based editing. The workflow supports keyboard submission, list selection, context menus, swipe actions, semantic colors, Dynamic Type, and VoiceOver labels.

The Home toolbar, quick actions, Mac command menu, App Shortcut, widget quick action, and `pantrio://storage-scan` deep link all open the same workflow.

## Tests

Portable Swift Testing covers:

- Barcode-supported local product reuse.
- Conservative overlap merging.
- Existing single-batch reconciliation.
- Ambiguous multiple-batch behavior.
- Review gating.
- Decimal observed-quantity rules.

The Apple integration target covers:

- Creating a separate dated batch without duplicating a known product.
- Explicit replacement of one active batch quantity.
- Rejection of a missing or inactive replacement target before mutation.
- Atomic rejection of duplicate replacement targets.
- Recording a value-proportional adjustment event when the confirmed quantity decreases.
- Preventing product reuse and batch replacement across households.
- Rejecting an explicit missing household instead of silently falling back to another household.

Image-quality, Foundation Models availability, camera permission, Photos/Files import, VoiceOver, and device performance require Xcode 27 and real-device testing.

## Future extension points

`StorageImageAnalyzing` allows a future Core ML detector or another Apple-native analyzer without changing capture, review, or persistence. A future tap-to-segment workflow can let the user isolate a missed object and analyze the crop. Any future network product lookup must remain optional, disclose its data handling, and preserve manual confirmation.
