import Foundation
import PantrioCore
import SwiftData

@MainActor
enum StorageScanInventoryWriter {
  static func save(
    candidates: [VisualFoodCandidate],
    householdID: UUID?,
    modelContainer: ModelContainer
  ) async throws -> VisualInventoryImportResult {
    let selected = candidates.filter { $0.isSelected && $0.importAction != .skip }
    guard !selected.isEmpty else { throw StorageScanError.noSelectedItems }
    if let invalid = selected.first(where: { !$0.canImport }) {
      throw StorageScanError.invalidCandidate(invalid.trimmedName)
    }

    let commands = selected.map(VisualInventoryImportCommand.init(candidate:))
    let store = PantrioDataStore(modelContainer: modelContainer)
    let result = try await store.importVisualInventory(
      commands,
      householdID: householdID
    )
    WidgetRefreshService.reloadAll()
    return result
  }
}
