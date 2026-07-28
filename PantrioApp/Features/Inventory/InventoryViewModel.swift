import Foundation
import Observation
import PantrioCore

enum InventoryPresentation: String, CaseIterable, Identifiable {
  case list
  case grid

  var id: String { rawValue }
  var symbolName: String { self == .list ? "list.bullet" : "square.grid.2x2" }
}

@MainActor
@Observable
final class InventoryViewModel {
  var searchText = ""
  var filter: InventorySmartFilter = .all
  var sort: InventorySortOption = .expiration
  var presentation: InventoryPresentation = .list
  var selectedIDs = Set<UUID>()
  var moveDestination: StorageLocation?
  var errorMessage: String?

  func filtered(_ source: [InventoryBatch], now: Date = .now, calendar: Calendar = .current)
    -> [InventoryBatch]
  {
    source
      .filter(\.isActive)
      .filter { matchesSearch($0) }
      .filter { matchesFilter($0, now: now, calendar: calendar) }
      .sorted(by: sortPredicate)
  }

  private func matchesSearch(_ batch: InventoryBatch) -> Bool {
    let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !needle.isEmpty else { return true }
    let fields = [
      batch.displayName,
      batch.displayBrand ?? "",
      batch.foodItem?.barcode ?? "",
      batch.category.displayName,
      batch.storageLocation.displayName,
      batch.purchase?.storeName ?? "",
      batch.purchase?.recognizedReceiptText ?? "",
    ]
    return fields.contains { $0.localizedCaseInsensitiveContains(needle) }
  }

  private func matchesFilter(_ batch: InventoryBatch, now: Date, calendar: Calendar) -> Bool {
    switch filter {
    case .all: true
    case .expiringThisWeek:
      ExpirationRules.isExpiring(batch.expirationDate, withinDays: 7, now: now, calendar: calendar)
    case .expiredDate:
      ExpirationRules.bucket(
        for: batch.expirationDate, now: now, useSoonDays: 0, calendar: calendar) == .pastSavedDate
    case .lowStock:
      InventoryRules.isLowStock(quantity: batch.quantity, threshold: batch.lowStockThreshold)
        || batch.status == .low
    case .recentlyPurchased:
      batch.purchaseDate >= (calendar.date(byAdding: .day, value: -14, to: now) ?? .distantPast)
    case .neverUsed:
      batch.events.isEmpty
    case .frequentlyWasted:
      batch.events.filter { $0.reason == .discarded || $0.reason == .spoiled }.count >= 2
    case .missingExpiration:
      batch.expirationDate == nil
    case .missingPrice:
      batch.totalPrice == nil && batch.unitPrice == nil
    }
  }

  private func sortPredicate(_ lhs: InventoryBatch, _ rhs: InventoryBatch) -> Bool {
    switch sort {
    case .expiration:
      (lhs.expirationDate ?? .distantFuture) < (rhs.expirationDate ?? .distantFuture)
    case .name:
      lhs.displayName.localizedStandardCompare(rhs.displayName) == .orderedAscending
    case .recentlyAdded:
      lhs.createdAt > rhs.createdAt
    case .quantity:
      lhs.quantity > rhs.quantity
    case .value:
      (lhs.estimatedValue ?? .zero) > (rhs.estimatedValue ?? .zero)
    }
  }
}
