import AppIntents
import Foundation
import PantrioCore

private enum InventoryIntentWriter {
  static func add(
    name: String,
    quantity: Decimal,
    unit: InventoryUnitIntentValue,
    location: StorageLocation,
    price: Decimal? = nil
  ) async throws -> InventoryBatchEntity {
    let store = try await IntentDataProvider.shared.dataStore()
    let snapshot = try await store.addInventory(
      name: name,
      quantity: IntentDecimal.quantity(quantity),
      unit: unit.domainValue,
      location: location,
      totalPrice: try IntentDecimal.optionalPrice(price)
    )
    return InventoryBatchEntity(snapshot: snapshot)
  }
}

struct AddItemToPantryIntent: AppIntent {
  static let title: LocalizedStringResource = "Add Item to Pantry"
  static let description = IntentDescription("Adds a food item to the household pantry.")

  @Parameter(title: "Item", requestValueDialog: "What should I add to the pantry?")
  var name: String

  @Parameter(title: "Quantity", default: 1, inclusiveRange: (lowerBound: 0.01, upperBound: 10_000))
  var quantity: Double

  @Parameter(title: "Unit", default: .item)
  var unit: InventoryUnitIntentValue

  static var parameterSummary: some ParameterSummary {
    Summary("Add \(\.$name) to my pantry") {
      \.$quantity
      \.$unit
    }
  }

  func perform() async throws -> some IntentResult & ReturnsValue<InventoryBatchEntity>
    & ProvidesDialog
  {
    let entity = try await InventoryIntentWriter.add(
      name: name,
      quantity: Decimal(quantity),
      unit: unit,
      location: .pantry
    )
    return .result(value: entity, dialog: "Added \(name) to your pantry.")
  }
}

struct AddItemToRefrigeratorIntent: AppIntent {
  static let title: LocalizedStringResource = "Add Item to Refrigerator"
  static let description = IntentDescription("Adds a food item to the household refrigerator.")

  @Parameter(title: "Item", requestValueDialog: "What should I add to the refrigerator?")
  var name: String

  @Parameter(title: "Quantity", default: 1, inclusiveRange: (lowerBound: 0.01, upperBound: 10_000))
  var quantity: Double

  @Parameter(title: "Unit", default: .item)
  var unit: InventoryUnitIntentValue

  static var parameterSummary: some ParameterSummary {
    Summary("Add \(\.$name) to my refrigerator") {
      \.$quantity
      \.$unit
    }
  }

  func perform() async throws -> some IntentResult & ReturnsValue<InventoryBatchEntity>
    & ProvidesDialog
  {
    let entity = try await InventoryIntentWriter.add(
      name: name,
      quantity: Decimal(quantity),
      unit: unit,
      location: .refrigerator
    )
    return .result(value: entity, dialog: "Added \(name) to your refrigerator.")
  }
}

struct AddItemToFreezerIntent: AppIntent {
  static let title: LocalizedStringResource = "Add Item to Freezer"
  static let description = IntentDescription("Adds a food item to the household freezer.")

  @Parameter(title: "Item", requestValueDialog: "What should I add to the freezer?")
  var name: String

  @Parameter(title: "Quantity", default: 1, inclusiveRange: (lowerBound: 0.01, upperBound: 10_000))
  var quantity: Double

  @Parameter(title: "Unit", default: .item)
  var unit: InventoryUnitIntentValue

  static var parameterSummary: some ParameterSummary {
    Summary("Add \(\.$name) to my freezer") {
      \.$quantity
      \.$unit
    }
  }

  func perform() async throws -> some IntentResult & ReturnsValue<InventoryBatchEntity>
    & ProvidesDialog
  {
    let entity = try await InventoryIntentWriter.add(
      name: name,
      quantity: Decimal(quantity),
      unit: unit,
      location: .freezer
    )
    return .result(value: entity, dialog: "Added \(name) to your freezer.")
  }
}

struct AddPurchasedItemIntent: AppIntent {
  static let title: LocalizedStringResource = "Record a Purchased Item"
  static let description = IntentDescription(
    "Adds an item to inventory and records its purchase price.")

  @Parameter(title: "Item", requestValueDialog: "What did you buy?")
  var name: String

  @Parameter(
    title: "Price", description: "The total price paid for this item.",
    inclusiveRange: (lowerBound: 0, upperBound: 1_000_000))
  var price: Double

  @Parameter(title: "Location", default: .refrigerator)
  var location: StorageLocationIntentValue

  @Parameter(title: "Quantity", default: 1, inclusiveRange: (lowerBound: 0.01, upperBound: 10_000))
  var quantity: Double

  @Parameter(title: "Unit", default: .item)
  var unit: InventoryUnitIntentValue

  static var parameterSummary: some ParameterSummary {
    Summary("I bought \(\.$name) for \(\.$price)") {
      \.$location
      \.$quantity
      \.$unit
    }
  }

  func perform() async throws -> some IntentResult & ReturnsValue<InventoryBatchEntity>
    & ProvidesDialog
  {
    let entity = try await InventoryIntentWriter.add(
      name: name,
      quantity: Decimal(quantity),
      unit: unit,
      location: location.domainValue,
      price: Decimal(price)
    )
    return .result(value: entity, dialog: "Recorded \(name) in \(location.displayName).")
  }
}

struct MarkItemConsumedIntent: AppIntent {
  static let title: LocalizedStringResource = "Mark Item Consumed"
  static let description = IntentDescription("Marks an active inventory batch as consumed.")

  @Parameter(title: "Inventory Item", requestValueDialog: "Which item was consumed?")
  var item: InventoryBatchEntity

  static var parameterSummary: some ParameterSummary {
    Summary("Mark \(\.$item) as consumed")
  }

  func perform() async throws -> some IntentResult & ProvidesDialog {
    let store = try await IntentDataProvider.shared.dataStore()
    try await store.finishBatch(id: item.id, reason: .consumed)
    return .result(dialog: "Marked \(item.name) as consumed.")
  }
}

struct MarkItemFinishedIntent: AppIntent {
  static let title: LocalizedStringResource = "Mark Item Finished"
  static let description = IntentDescription(
    "Marks an active inventory batch as finished and records it as consumed.")

  @Parameter(title: "Inventory Item", requestValueDialog: "Which item is finished?")
  var item: InventoryBatchEntity

  static var parameterSummary: some ParameterSummary {
    Summary("Mark \(\.$item) as finished")
  }

  func perform() async throws -> some IntentResult & ProvidesDialog {
    let store = try await IntentDataProvider.shared.dataStore()
    try await store.finishBatch(id: item.id, reason: .consumed)
    return .result(dialog: "Marked \(item.name) as finished.")
  }
}
