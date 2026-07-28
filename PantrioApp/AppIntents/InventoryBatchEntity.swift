import AppIntents
import Foundation
import PantrioCore

struct InventoryBatchEntity: AppEntity, Hashable, Sendable {
  static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Inventory Batch")
  static let defaultQuery = InventoryBatchEntityQuery()

  let id: UUID
  let name: String
  let quantityDescription: String
  let location: StorageLocationIntentValue
  let expirationDate: Date?

  init(snapshot: InventoryBatchSnapshot) {
    id = snapshot.id
    name = snapshot.name
    quantityDescription =
      "\(snapshot.quantity.formatted(.number.precision(.fractionLength(0...2)))) \(snapshot.unit.displayName)"
    location = StorageLocationIntentValue(rawValue: snapshot.storageLocation.rawValue) ?? .other
    expirationDate = snapshot.expirationDate
  }

  var displayRepresentation: DisplayRepresentation {
    let savedDateText =
      expirationDate.map {
        " · \($0.formatted(date: .abbreviated, time: .omitted))"
      } ?? ""
    return DisplayRepresentation(
      title: "\(name)",
      subtitle: "\(quantityDescription) · \(location.displayName)\(savedDateText)",
      image: .init(systemName: location.domainValue.symbolName)
    )
  }
}

struct InventoryBatchEntityQuery: EntityStringQuery {
  func entities(for identifiers: [InventoryBatchEntity.ID]) async throws -> [InventoryBatchEntity] {
    let store = try await IntentDataProvider.shared.dataStore()
    return try await store.activeBatches(for: identifiers).map(InventoryBatchEntity.init)
  }

  func entities(matching string: String) async throws -> [InventoryBatchEntity] {
    let store = try await IntentDataProvider.shared.dataStore()
    return try await store.activeBatches(matching: string, limit: 50).map(InventoryBatchEntity.init)
  }

  func suggestedEntities() async throws -> [InventoryBatchEntity] {
    let store = try await IntentDataProvider.shared.dataStore()
    return try await store.activeBatches(limit: 25).map(InventoryBatchEntity.init)
  }
}
