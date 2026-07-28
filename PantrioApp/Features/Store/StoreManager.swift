import Foundation
import Observation
import PantrioCore
import StoreKit

@MainActor
@Observable
final class StoreManager {
  enum LoadState: Equatable {
    case idle
    case loading
    case ready
    case failed(String)
  }

  private(set) var products: [Product] = []
  private(set) var tier: EntitlementTier = .free
  private(set) var loadState: LoadState = .idle
  private(set) var isPurchasing = false
  private(set) var isRestoring = false
  var purchaseMessage: String?

  private let productIdentifiers: Set<String>
  private var updatesTask: Task<Void, Never>?
  private var hasStarted = false

  init(
    productIdentifiers: Set<String> = [
      AppConstants.annualProductIdentifier,
      AppConstants.lifetimeProductIdentifier,
    ]
  ) {
    self.productIdentifiers = productIdentifiers
  }

  isolated deinit {
    updatesTask?.cancel()
  }

  func start() async {
    guard !hasStarted else { return }
    hasStarted = true
    observeTransactions()
    await reloadProducts()
    await refreshEntitlements()
  }

  func reloadProducts() async {
    loadState = .loading
    do {
      products = try await Product.products(for: productIdentifiers)
        .sorted(by: productSort)
      loadState = .ready
    } catch {
      loadState = .failed(error.localizedDescription)
    }
  }

  @discardableResult
  func purchase(_ product: Product) async -> Bool {
    isPurchasing = true
    purchaseMessage = nil
    defer { isPurchasing = false }

    do {
      let result = try await product.purchase()
      switch result {
      case .success(let verification):
        let transaction = try verified(verification)
        await transaction.finish()
        await refreshEntitlements()
        purchaseMessage = "Pantrio Pro is now active."
        return true
      case .pending:
        purchaseMessage =
          "The purchase is pending approval. Pro will activate after Apple completes it."
        return false
      case .userCancelled:
        return false
      @unknown default:
        purchaseMessage = "The purchase could not be completed."
        return false
      }
    } catch {
      purchaseMessage = error.localizedDescription
      return false
    }
  }

  func restorePurchases() async {
    isRestoring = true
    purchaseMessage = nil
    defer { isRestoring = false }
    do {
      try await AppStore.sync()
      await refreshEntitlements()
      purchaseMessage =
        tier == .pro
        ? "Your Pantrio Pro purchase was restored."
        : "No active Pantrio Pro purchase was found for this Apple Account."
    } catch {
      purchaseMessage = error.localizedDescription
    }
  }

  func refreshEntitlements() async {
    var hasProEntitlement = false
    for await result in Transaction.currentEntitlements {
      guard let transaction = try? verified(result),
        productIdentifiers.contains(transaction.productID),
        transaction.revocationDate == nil
      else { continue }
      hasProEntitlement = true
    }
    tier = hasProEntitlement ? .pro : .free
  }

  func product(withID identifier: String) -> Product? {
    products.first { $0.id == identifier }
  }

  private func observeTransactions() {
    updatesTask?.cancel()
    updatesTask = Task { [weak self] in
      for await result in Transaction.updates {
        guard !Task.isCancelled else { return }
        guard let transaction = try? Self.verified(result) else { continue }
        await transaction.finish()
        await self?.refreshEntitlements()
      }
    }
  }

  nonisolated private static func verified<T>(_ result: VerificationResult<T>) throws -> T {
    switch result {
    case .verified(let value): value
    case .unverified(_, let error): throw error
    }
  }

  private func verified<T>(_ result: VerificationResult<T>) throws -> T {
    try Self.verified(result)
  }

  private func productSort(_ lhs: Product, _ rhs: Product) -> Bool {
    if lhs.id == AppConstants.annualProductIdentifier { return true }
    if rhs.id == AppConstants.annualProductIdentifier { return false }
    return lhs.displayPrice < rhs.displayPrice
  }
}

#if DEBUG
  extension StoreManager {
    static var preview: StoreManager {
      let manager = StoreManager()
      manager.loadState = .ready
      return manager
    }

    static var proPreview: StoreManager {
      let manager = StoreManager()
      manager.tier = .pro
      manager.loadState = .ready
      return manager
    }
  }
#endif
