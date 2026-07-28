import AppIntents
import PantrioCore

enum StorageLocationIntentValue: String, AppEnum, CaseIterable, Sendable {
  case refrigerator
  case freezer
  case pantry
  case counter
  case other

  static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Storage Location")
  static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
    .refrigerator: "Refrigerator",
    .freezer: "Freezer",
    .pantry: "Pantry",
    .counter: "Counter",
    .other: "Other",
  ]

  var displayName: String {
    switch self {
    case .refrigerator: "Refrigerator"
    case .freezer: "Freezer"
    case .pantry: "Pantry"
    case .counter: "Counter"
    case .other: "Other"
    }
  }

  var domainValue: StorageLocation {
    switch self {
    case .refrigerator: .refrigerator
    case .freezer: .freezer
    case .pantry: .pantry
    case .counter: .counter
    case .other: .other
    }
  }
}

enum InventoryUnitIntentValue: String, AppEnum, CaseIterable, Sendable {
  case item
  case package
  case bottle
  case can
  case carton
  case bag
  case box
  case pound
  case ounce
  case kilogram
  case gram
  case liter
  case milliliter
  case gallon
  case cup
  case serving

  static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Inventory Unit")
  static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
    .item: "Item",
    .package: "Package",
    .bottle: "Bottle",
    .can: "Can",
    .carton: "Carton",
    .bag: "Bag",
    .box: "Box",
    .pound: "Pound",
    .ounce: "Ounce",
    .kilogram: "Kilogram",
    .gram: "Gram",
    .liter: "Liter",
    .milliliter: "Milliliter",
    .gallon: "Gallon",
    .cup: "Cup",
    .serving: "Serving",
  ]

  var domainValue: InventoryUnit {
    InventoryUnit(rawValue: rawValue) ?? .item
  }
}
