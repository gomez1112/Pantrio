# CloudKit and SwiftData Setup

Pantrio is local-first. Its production container factory first attempts to create a SwiftData store backed by the user's private CloudKit database. When that initialization is unavailable, it creates a local App Group store and exposes the fallback state in Settings.

## Identifiers included in the sample project

The checked-in project uses placeholders:

- App bundle: `com.example.Pantrio`
- Widget extension: `com.example.Pantrio.widgets`
- Receipt share extension: `com.example.Pantrio.receipt-share`
- App Group: `group.com.example.Pantrio`
- CloudKit container: `iCloud.com.example.Pantrio`

Replace every placeholder before signing or creating App Store Connect records. Keep the values in target build settings, entitlements, `AppConstants`, and `PantrioIdentifiers` synchronized.

## Xcode capability setup

For the Pantrio app target:

1. Select the final Apple Developer team.
2. Add iCloud with CloudKit enabled.
3. Select or create the final CloudKit container.
4. Add the shared App Group.
5. Keep Background Modes limited to capabilities the final product actually needs.

For the widget target:

1. Use the same App Group.
2. Use the same CloudKit container if the widget directly opens the shared SwiftData store.
3. Confirm signing creates an extension provisioning profile with both entitlements.

For the receipt share target:

1. Use the same App Group.
2. Do not add CloudKit unless the extension later needs it. The included extension writes only to the App Group inbox.

## Development schema

Run the app against the development environment and exercise each model type before deploying the schema:

- Household
- FoodItem
- InventoryBatch
- ShoppingListItem
- Purchase
- PurchaseLineItem
- Store
- WasteRecord
- BarcodeScanRecord
- UsageLedger

Create data that covers optional relationships and external-storage fields. Inspect the CloudKit Console for the generated record types and indexes. Confirm that all stored properties have defaults or are optional, which is important for SwiftData/CloudKit compatibility.

After validation, deploy the development schema to production through CloudKit Console before submitting a production build. A production app cannot create missing production indexes or fields on demand in the same way as a development environment.

## App Group store

The App Group is used so the app, widgets, App Intents, and receipt inbox can coordinate locally. The persistence factory stores the SQLite database in the shared container when one is available. The receipt share extension writes a copied source document and a small metadata sidecar into a dedicated inbox folder. The main app deletes both after import or explicit removal.

Test the following with real signed builds:

- App Group container is available to all intended targets.
- Widgets see changes after timeline reload.
- App Intents see the same household as the main app.
- Share-extension receipts appear in the main app inbox.
- Removing the app clears local App Group data as expected for the installation.

## Failure and account-change behavior

CloudKit conditions are not exceptional user behavior. Test:

- iCloud signed out.
- iCloud Drive disabled.
- Restricted account.
- Network unavailable.
- First launch while offline.
- Account switch.
- Device restored from backup.
- CloudKit quota or service errors.

Pantrio must remain useful locally. Do not delete a working local store because CloudKit is temporarily unavailable. Surface the current persistence mode in Settings and allow retrying through a future explicit migration workflow rather than silently replacing databases.

## Multi-user household sharing

Private-database synchronization across one person's devices is not the same as household sharing. The current project reserves metadata fields and a Pro integration point but does not claim that a local list of member names is a CloudKit share.

Before enabling household sharing in production, implement and test:

- A dedicated custom CloudKit zone or other sharing topology compatible with the final SwiftData strategy.
- `CKShare` creation and persistence.
- Participant invitation and acceptance.
- Read/write permissions.
- Share owner departure and participant removal.
- Conflict behavior for simultaneous edits.
- Migration of an existing private household into a shared household.
- Widget and App Intent access to accepted shares.
- Clear privacy and deletion language for owners and participants.

Keep the feature disabled until the complete lifecycle has been tested on multiple Apple IDs and devices.

## Production migration discipline

SwiftData schema changes must be planned as migrations rather than ad hoc edits. Before changing a shipped model:

1. Preserve stable identifiers.
2. Add optional/defaulted fields first when possible.
3. Define a versioned schema and migration plan for incompatible changes.
4. Test migration with copies of real-size stores.
5. Test CloudKit synchronization before and after migration.
6. Retain export compatibility or provide an explicit backup-version migration.
