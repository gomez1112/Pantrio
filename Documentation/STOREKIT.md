# StoreKit 2 and Freemium Setup

Pantrio uses StoreKit 2 with one auto-renewable annual subscription and one non-consumable lifetime purchase.

## Development product identifiers

The sample configuration contains:

- `com.example.Pantrio.pro.annual`
- `com.example.Pantrio.pro.lifetime`

These identifiers are placeholders. Replace them in App Store Connect, `Configuration/Pantrio.storekit`, `AppConstants`, and any test expectations before release.

## Included free-tier rules

The shared `FeatureAccess` rules define a testable free tier:

- Up to 40 active inventory batches.
- Three confirmed receipt imports per calendar month.
- The latest 20 barcode-history records.
- Manual inventory entry.
- Basic shopping list.
- Basic saved-date reminders.

Pro access unlocks unlimited inventory and receipt processing, full insights and history, export, advanced widgets, smart suggestions, Mac power tools, and the future household-sharing implementation.

Limits are applied at the workflow boundary. Existing user data is never deleted merely because an entitlement expires. A user who loses Pro access can continue to view existing data and use free features; new actions that exceed a free limit explain the limit and offer the paywall.

## StoreManager responsibilities

`StoreManager`:

- Loads products from `Product.products(for:)`.
- Observes verified transaction updates.
- Derives access from `Transaction.currentEntitlements`.
- Finishes verified transactions.
- Calls `AppStore.sync()` for explicit restore.
- Exposes loading, purchasing, error, and entitlement state through `@Observable` main-actor state.

Unverified transactions never grant access.

## Paywall principles

The paywall is designed to appear after value has been demonstrated or when the user approaches a clear free-tier boundary. It must not use:

- Fake countdowns or urgency.
- Preselected consent.
- Misleading crossed-out prices.
- Claims that cancellation is difficult or impossible.
- Hidden restore controls.
- Blocking access to already-created user data.

The annual and lifetime options show Apple-provided localized display prices. Subscription terms and cancellation wording should match the final App Store Connect metadata.

## Local StoreKit testing

The shared `Pantrio` scheme references `Configuration/Pantrio.storekit`.

In Xcode:

1. Select the Pantrio scheme.
2. Open **Product > Scheme > Edit Scheme**.
3. Confirm the StoreKit configuration is selected for Run and Test.
4. Run with a fresh simulator or reset StoreKit transactions through Xcode.
5. Test annual purchase, lifetime purchase, restore, expiration, revocation, interrupted purchase, Ask to Buy, and no-network behavior.

The `PantrioTests` target contains Swift Testing cases backed by `StoreKitTest`. Keep StoreKit tests serialized because they mutate shared simulated transaction state.

## App Store Connect setup

For production:

1. Create a subscription group.
2. Add the annual auto-renewable subscription.
3. Add the lifetime non-consumable.
4. Localize display names, descriptions, and subscription-group text.
5. Configure availability, pricing, tax category, and review screenshots.
6. Add required subscription terms and privacy/support destinations to the product page.
7. Test using Sandbox Apple IDs and TestFlight, not only the local StoreKit file.

The lifetime purchase and annual subscription grant the same Pro feature set in this baseline. If future tiers differ, replace the single boolean entitlement with an explicit capability set and add migration tests.

## Entitlement testing matrix

At minimum, verify:

- No products returned.
- Product metadata loading error.
- Annual subscription active.
- Annual subscription expired.
- Annual subscription revoked/refunded.
- Lifetime purchase active.
- Both products active.
- Purchase pending.
- User cancellation.
- Unverified transaction.
- Restore with no purchases.
- Restore on a second device.
- Existing over-limit inventory after entitlement expiration.
