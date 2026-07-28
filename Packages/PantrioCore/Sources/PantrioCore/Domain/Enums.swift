import Foundation

public protocol PantrioPersistableEnum: RawRepresentable, CaseIterable, Codable, Sendable, Hashable
where RawValue == String {}

public enum FoodCategory: String, PantrioPersistableEnum, Identifiable {
  case produce
  case dairy
  case meat
  case seafood
  case bakery
  case grains
  case cannedGoods
  case frozen
  case snacks
  case beverages
  case condiments
  case spices
  case household
  case other

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .produce: "Produce"
    case .dairy: "Dairy"
    case .meat: "Meat"
    case .seafood: "Seafood"
    case .bakery: "Bakery"
    case .grains: "Grains & Pasta"
    case .cannedGoods: "Canned Goods"
    case .frozen: "Frozen"
    case .snacks: "Snacks"
    case .beverages: "Beverages"
    case .condiments: "Condiments"
    case .spices: "Spices"
    case .household: "Household"
    case .other: "Other"
    }
  }

  public var symbolName: String {
    switch self {
    case .produce: "carrot"
    case .dairy: "waterbottle"
    case .meat: "fork.knife"
    case .seafood: "fish"
    case .bakery: "birthday.cake"
    case .grains: "takeoutbag.and.cup.and.straw"
    case .cannedGoods: "shippingbox"
    case .frozen: "snowflake"
    case .snacks: "popcorn"
    case .beverages: "cup.and.saucer"
    case .condiments: "flask"
    case .spices: "leaf"
    case .household: "house"
    case .other: "square.grid.2x2"
    }
  }
}

public enum StorageLocation: String, PantrioPersistableEnum, Identifiable {
  case refrigerator
  case freezer
  case pantry
  case counter
  case other

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .refrigerator: "Refrigerator"
    case .freezer: "Freezer"
    case .pantry: "Pantry"
    case .counter: "Counter"
    case .other: "Other"
    }
  }

  public var symbolName: String {
    switch self {
    case .refrigerator: "refrigerator"
    case .freezer: "snowflake"
    case .pantry: "cabinet"
    case .counter: "square.split.bottomrightquarter"
    case .other: "archivebox"
    }
  }
}

public enum InventoryUnit: String, PantrioPersistableEnum, Identifiable {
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

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .item: "item"
    case .package: "package"
    case .bottle: "bottle"
    case .can: "can"
    case .carton: "carton"
    case .bag: "bag"
    case .box: "box"
    case .pound: "lb"
    case .ounce: "oz"
    case .kilogram: "kg"
    case .gram: "g"
    case .liter: "L"
    case .milliliter: "mL"
    case .gallon: "gal"
    case .cup: "cup"
    case .serving: "serving"
    }
  }

  public var pluralDisplayName: String {
    switch self {
    case .pound, .ounce, .kilogram, .gram, .liter, .milliliter, .gallon:
      displayName
    default:
      "\(displayName)s"
    }
  }
}

public enum InventoryStatus: String, PantrioPersistableEnum, Identifiable {
  case available
  case low
  case consumed
  case discarded
  case expired

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .available: "Available"
    case .low: "Low"
    case .consumed: "Consumed"
    case .discarded: "Discarded"
    case .expired: "Expired"
    }
  }
}

public enum ExpirationDateKind: String, PantrioPersistableEnum, Identifiable {
  case bestBy
  case useBy
  case userEstimate

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .bestBy: "Best by"
    case .useBy: "Use by"
    case .userEstimate: "Estimated date"
    }
  }
}

public enum PurchaseImportMethod: String, PantrioPersistableEnum, Identifiable {
  case manual
  case barcodeAssisted
  case receipt

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .manual: "Manual"
    case .barcodeAssisted: "Barcode assisted"
    case .receipt: "Receipt import"
    }
  }
}

public enum WasteReason: String, PantrioPersistableEnum, Identifiable {
  case consumed
  case discarded
  case spoiled
  case donated
  case adjusted

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .consumed: "Consumed"
    case .discarded: "Discarded"
    case .spoiled: "Spoiled"
    case .donated: "Donated"
    case .adjusted: "Adjusted"
    }
  }
}

public enum ConfidenceLevel: String, PantrioPersistableEnum, Identifiable, Comparable {
  case low
  case medium
  case high

  public var id: String { rawValue }

  public var displayName: String { rawValue.capitalized }

  private var rank: Int {
    switch self {
    case .low: 0
    case .medium: 1
    case .high: 2
    }
  }

  public static func < (lhs: ConfidenceLevel, rhs: ConfidenceLevel) -> Bool {
    lhs.rank < rhs.rank
  }
}

public enum InventorySortOption: String, PantrioPersistableEnum, Identifiable {
  case expiration
  case name
  case recentlyAdded
  case quantity
  case value

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .expiration: "Expiration"
    case .name: "Name"
    case .recentlyAdded: "Recently Added"
    case .quantity: "Quantity"
    case .value: "Value"
    }
  }
}

public enum InventorySmartFilter: String, PantrioPersistableEnum, Identifiable {
  case all
  case expiringThisWeek
  case expiredDate
  case lowStock
  case recentlyPurchased
  case neverUsed
  case frequentlyWasted
  case missingExpiration
  case missingPrice

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .all: "All Items"
    case .expiringThisWeek: "Expiring This Week"
    case .expiredDate: "Past Saved Date"
    case .lowStock: "Low Stock"
    case .recentlyPurchased: "Recently Purchased"
    case .neverUsed: "Never Used"
    case .frequentlyWasted: "Frequently Wasted"
    case .missingExpiration: "Missing Dates"
    case .missingPrice: "Missing Prices"
    }
  }
}

public enum ReceiptRetentionPreference: String, PantrioPersistableEnum, Identifiable {
  case retainOriginal
  case structuredDataOnly

  public var id: String { rawValue }
}
