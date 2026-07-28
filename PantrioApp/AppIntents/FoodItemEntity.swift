import AppIntents
import Foundation
import PantrioCore

struct FoodItemEntity: AppEntity, Hashable, Sendable {
  static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Food Item")
  static let defaultQuery = FoodItemEntityQuery()

  let id: UUID
  let name: String
  let brand: String?
  let barcode: String?
  let defaultLocation: StorageLocationIntentValue

  init(snapshot: FoodItemSnapshot) {
    id = snapshot.id
    name = snapshot.name
    brand = snapshot.brand
    barcode = snapshot.barcode
    defaultLocation =
      StorageLocationIntentValue(rawValue: snapshot.defaultStorageLocation.rawValue) ?? .pantry
  }

  var displayRepresentation: DisplayRepresentation {
    let detail =
      brand.map { "\($0) · \(defaultLocation.displayName)" }
      ?? defaultLocation.displayName
    return DisplayRepresentation(
      title: "\(name)",
      subtitle: "\(detail)",
      image: .init(systemName: defaultLocation.domainValue.symbolName)
    )
  }
}

struct FoodItemEntityQuery: EntityStringQuery {
  func entities(for identifiers: [FoodItemEntity.ID]) async throws -> [FoodItemEntity] {
    let store = try await IntentDataProvider.shared.dataStore()
    return try await store.foodItems(for: identifiers).map(FoodItemEntity.init)
  }

  func entities(matching string: String) async throws -> [FoodItemEntity] {
    let store = try await IntentDataProvider.shared.dataStore()
    return try await store.foodItems(matching: string, limit: 40).map(FoodItemEntity.init)
  }

  func suggestedEntities() async throws -> [FoodItemEntity] {
    let store = try await IntentDataProvider.shared.dataStore()
    return try await store.foodItems(limit: 20).map(FoodItemEntity.init)
  }
}
