import Foundation
import PantrioCore
import SwiftData

actor IntentDataProvider {
  static let shared = IntentDataProvider()

  private var store: PantrioDataStore?

  func dataStore() async throws -> PantrioDataStore {
    if let store {
      return store
    }

    let container = try await MainActor.run {
      try PantrioModelContainerFactory.makeProduction(
        configuration: PantrioPersistenceConfiguration(
          appGroupIdentifier: AppConstants.appGroupIdentifier,
          cloudKitContainerIdentifier: AppConstants.cloudKitContainerIdentifier
        )
      ).container
    }
    let store = PantrioDataStore(modelContainer: container)
    self.store = store
    return store
  }
}

enum PantrioIntentError: LocalizedError, Sendable {
  case invalidQuantity
  case invalidPrice

  var errorDescription: String? {
    switch self {
    case .invalidQuantity:
      "Quantity must be greater than zero."
    case .invalidPrice:
      "Price must be zero or greater."
    }
  }
}

enum IntentDecimal {
  static func quantity(_ value: Decimal) throws -> Decimal {
    guard value > .zero else { throw PantrioIntentError.invalidQuantity }
    return value
  }

  static func optionalPrice(_ value: Decimal?) throws -> Decimal? {
    guard let value else { return nil }
    guard value >= .zero else { throw PantrioIntentError.invalidPrice }
    return DecimalSupport.rounded(value, scale: 2)
  }
}
