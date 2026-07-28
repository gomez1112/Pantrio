import Foundation
import Observation
import PantrioCore

struct ManualEntryDraft: Sendable {
  var name = ""
  var brand = ""
  var quantity: Decimal = 1
  var unit: InventoryUnit = .item
  var category: FoodCategory = .other
  var storageLocation: StorageLocation = .pantry
  var purchaseDate: Date = .now
  var hasExpirationDate = false
  var expirationDate: Date = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
  var expirationDateKind: ExpirationDateKind = .userEstimate
  var hasPrice = false
  var totalPrice: Decimal = .zero
  var storeName = ""
  var barcode = ""
  var photoData: Data?
  var notes = ""
  var hasLowStockThreshold = false
  var lowStockThreshold: Decimal = 1

  var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
  var canSave: Bool {
    guard !trimmedName.isEmpty, quantity > .zero else { return false }
    if hasPrice, totalPrice < .zero { return false }
    if hasLowStockThreshold, lowStockThreshold <= .zero { return false }
    return true
  }
}

@MainActor
@Observable
final class ManualEntryFormModel {
  var draft: ManualEntryDraft
  var isShowingDetails: Bool
  var isSaving = false
  var errorMessage: String?

  init(draft: ManualEntryDraft = ManualEntryDraft(), showDetails: Bool = false) {
    self.draft = draft
    self.isShowingDetails = showDetails
  }

  func applyKnownProduct(_ item: FoodItem) {
    draft.name = item.name
    draft.brand = item.brand ?? ""
    draft.barcode = item.barcode ?? draft.barcode
    draft.category = item.category
    draft.storageLocation = item.defaultStorageLocation
    draft.unit = item.defaultUnit
    if let days = item.defaultShelfLifeDays {
      draft.hasExpirationDate = true
      draft.expirationDate =
        Calendar.current.date(byAdding: .day, value: days, to: draft.purchaseDate)
        ?? draft.expirationDate
    }
  }
}

enum ManualEntryMode: Sendable {
  case quick
  case detailed
}
