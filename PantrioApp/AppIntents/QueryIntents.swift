import AppIntents
import Foundation
import PantrioCore

struct FindExpiringSoonIntent: AppIntent {
  static let title: LocalizedStringResource = "Find Items Expiring Soon"
  static let description = IntentDescription(
    "Finds active inventory batches approaching their saved dates. Saved dates are organizational estimates, not food-safety guarantees."
  )

  @Parameter(title: "Within Days", default: 7, inclusiveRange: (lowerBound: 0, upperBound: 90))
  var days: Int

  static var parameterSummary: some ParameterSummary {
    Summary("Find items expiring within \(\.$days) days")
  }

  func perform() async throws -> some IntentResult & ReturnsValue<[InventoryBatchEntity]>
    & ProvidesDialog
  {
    let store = try await IntentDataProvider.shared.dataStore()
    let entities = try await store.batchesExpiring(withinDays: days).map(InventoryBatchEntity.init)
    let dialog: IntentDialog =
      entities.isEmpty
      ? "Nothing has a saved date in the next \(days) days."
      : "Found \(entities.count) items with saved dates in the next \(days) days. Please review each item before deciding whether to use it."
    return .result(value: entities, dialog: dialog)
  }
}

struct ListStorageContentsIntent: AppIntent {
  static let title: LocalizedStringResource = "List Food in a Storage Location"
  static let description = IntentDescription(
    "Lists active food in a refrigerator, freezer, pantry, counter, or other storage location.")

  @Parameter(title: "Location", requestValueDialog: "Which storage location should I check?")
  var location: StorageLocationIntentValue

  static var parameterSummary: some ParameterSummary {
    Summary("What is in my \(\.$location)?")
  }

  func perform() async throws -> some IntentResult & ReturnsValue<[InventoryBatchEntity]>
    & ProvidesDialog
  {
    let store = try await IntentDataProvider.shared.dataStore()
    let entities = try await store.contents(of: location.domainValue).map(InventoryBatchEntity.init)
    let dialog: IntentDialog =
      entities.isEmpty
      ? "Your \(location.displayName) has no active items in Pantrio."
      : "There are \(entities.count) active items in your \(location.displayName)."
    return .result(value: entities, dialog: dialog)
  }
}
