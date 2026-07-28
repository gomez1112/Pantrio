# Testing Pantrio

Pantrio uses Swift Testing throughout. XCTest case classes are intentionally absent.

## Portable validation

From the repository root on any environment with a compatible Swift toolchain:

```bash
./Scripts/validate-portable.sh
```

This command:

- Parses every authored Swift source file.
- Runs the portable `PantrioCore` Swift Testing suites.
- Validates property lists, entitlements, privacy manifests, StoreKit JSON, the Xcode project, and the shared scheme.
- Verifies all app/extension/test Swift files belong to the expected target.
- Rejects prohibited patterns such as `ObservableObject`, `@Published`, `DispatchQueue`, `AnyView`, `GeometryReader`, C-style number formatting, and XCTest.

The Linux portable run does not type-check Apple SDK APIs. Parsing proves syntax only for files that import SwiftUI, SwiftData, Vision, Foundation Models, StoreKit, App Intents, WidgetKit, CloudKit, AVFoundation, or UIKit.

## Xcode validation

On a Mac with Xcode 27 and the iOS 27/macOS 27 SDKs:

```bash
./Scripts/validate-xcode.sh
```

The script resolves the local package, builds the iOS Simulator and native macOS destinations, and runs the hosted Swift Testing target on an iPhone simulator. Review warnings as well as failures.

Also run targeted destinations appropriate to the installed Xcode version, including at least one iPad simulator and a physical Apple Intelligence-capable iPhone or iPad.

## StoreKit

The shared `Pantrio` scheme references `Configuration/Pantrio.storekit`. Run purchase and restore tests with StoreKit testing enabled, then repeat against an App Store Connect sandbox account before release. Confirm annual, lifetime, expired, revoked, upgraded, restored, interrupted, and unverified transaction states.

## Scan a Space device matrix

Test the visual inventory workflow in each recognition state:

- Foundation Models available.
- Apple Intelligence disabled.
- Device not eligible.
- Model not ready.
- One photo's semantic analysis fails while Vision succeeds.
- Complete Vision-only fallback.

Use representative images:

- Refrigerator overview plus overlapping shelf close-ups.
- Refrigerator door and produce drawer.
- Pantry cans with readable and unreadable labels.
- Freezer packaging with glare and frost.
- Loose produce, opaque leftover containers, and nonfood household items.
- One product with a readable barcode.
- Multiple products with multiple visible barcodes.
- No recognizable grocery item.
- More than eight selected images.
- Corrupt or unsupported image input.

Verify that Pantrio never silently sums overlapping images, never marks an absent item consumed, never imports before review, never invents a price/date, preserves multiple dated batches, and clears photos after a successful save.

## Accessibility

Use Accessibility Inspector plus manual VoiceOver testing. Confirm that confidence and selection are not conveyed by color alone, every photo has a useful label and removal action, the review action is announced, the two-column Mac/iPad editor has a predictable focus order, and the Vision-only limitation is understandable.

## CloudKit and extensions

After replacing the example identifiers and signing every target, test:

- Local fallback with iCloud disabled.
- Private CloudKit synchronization across two devices signed into the same Apple ID.
- Widget reads and timeline refresh.
- Receipt share-extension inbox handoff.
- App Intent execution while the main app is not running.
- Deep links for barcode, Scan a Space, and receipt capture.

Cross-Apple-ID household sharing is not complete and must not be represented as tested.
