import Foundation
import PantrioCore
import SwiftData

actor WidgetDataProvider {
  static let shared = WidgetDataProvider()

  private var store: PantrioDataStore?

  func snapshot(at date: Date = .now) async -> PantrioWidgetSnapshot {
    do {
      let store = try await dataStore()
      return try await store.widgetSnapshot(now: date)
    } catch {
      return PantrioWidgetSnapshot(
        generatedAt: date,
        expiringItems: [],
        lowStockItems: [],
        activeShoppingCount: 0,
        monthlySpending: .zero,
        currencyCode: Locale.current.currency?.identifier ?? "USD"
      )
    }
  }

  private func dataStore() async throws -> PantrioDataStore {
    if let store {
      return store
    }
    let container = try await MainActor.run {
      try PantrioModelContainerFactory.makeProduction(
        configuration: PantrioPersistenceConfiguration(
          appGroupIdentifier: PantrioIdentifiers.appGroup,
          cloudKitContainerIdentifier: PantrioIdentifiers.cloudKitContainer
        )
      ).container
    }
    let store = PantrioDataStore(modelContainer: container)
    self.store = store
    return store
  }
}
