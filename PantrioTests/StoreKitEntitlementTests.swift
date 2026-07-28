import PantrioCore
import StoreKitTest
import Testing

@testable import Pantrio

@Suite("StoreKit 2 entitlements", .serialized)
struct StoreKitEntitlementTests {
  @Test("No transaction keeps the free tier")
  @MainActor
  func noPurchaseIsFree() async throws {
    let session = try SKTestSession(configurationFileNamed: "Pantrio")
    session.disableDialogs = true
    session.clearTransactions()

    let store = StoreManager()
    await store.start()
    await store.refreshEntitlements()
    #expect(store.tier == .free)
  }

  @Test("A verified lifetime transaction activates Pro")
  @MainActor
  func lifetimePurchaseActivatesPro() async throws {
    let session = try SKTestSession(configurationFileNamed: "Pantrio")
    session.disableDialogs = true
    session.clearTransactions()
    _ = try await session.buyProduct(identifier: AppConstants.lifetimeProductIdentifier)

    let store = StoreManager()
    await store.start()
    await store.refreshEntitlements()
    #expect(store.tier == .pro)
  }

  @Test("A verified annual subscription activates Pro")
  @MainActor
  func annualSubscriptionActivatesPro() async throws {
    let session = try SKTestSession(configurationFileNamed: "Pantrio")
    session.disableDialogs = true
    session.clearTransactions()
    _ = try await session.buyProduct(identifier: AppConstants.annualProductIdentifier)

    let store = StoreManager()
    await store.start()
    await store.refreshEntitlements()
    #expect(store.tier == .pro)
  }
}
