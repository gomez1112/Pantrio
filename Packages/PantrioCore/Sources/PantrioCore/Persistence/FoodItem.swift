#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class FoodItem {
    public var id: UUID = UUID()
    public var name: String = ""
    public var normalizedName: String = ""
    public var brand: String?
    public var normalizedBrand: String?
    public var barcode: String?
    public var normalizedBarcode: String?
    public var categoryRawValue: String = FoodCategory.other.rawValue
    public var defaultStorageLocationRawValue: String = StorageLocation.pantry.rawValue
    public var defaultUnitRawValue: String = InventoryUnit.item.rawValue
    public var defaultShelfLifeDays: Int?
    @Attribute(.externalStorage) public var imageData: Data?
    public var notes: String?
    public var createdAt: Date = Date()
    public var lastModifiedAt: Date = Date()

    public var household: Household?

    @Relationship(deleteRule: .nullify, inverse: \InventoryBatch.foodItem)
    public var inventoryBatches: [InventoryBatch] = []

    @Relationship(deleteRule: .nullify, inverse: \ShoppingListItem.foodItem)
    public var shoppingListItems: [ShoppingListItem] = []

    @Relationship(deleteRule: .nullify, inverse: \PurchaseLineItem.foodItem)
    public var purchaseLineItems: [PurchaseLineItem] = []

    public init(
      id: UUID = UUID(),
      name: String,
      brand: String? = nil,
      barcode: String? = nil,
      category: FoodCategory = .other,
      defaultStorageLocation: StorageLocation = .pantry,
      defaultUnit: InventoryUnit = .item,
      defaultShelfLifeDays: Int? = nil,
      imageData: Data? = nil,
      notes: String? = nil,
      createdAt: Date = .now,
      lastModifiedAt: Date = .now,
      household: Household? = nil
    ) {
      self.id = id
      self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
      self.normalizedName = name.normalizedProductName
      self.brand = brand?.nilIfBlank
      self.normalizedBrand = brand?.normalizedProductName.nilIfBlank
      self.barcode = barcode?.nilIfBlank
      self.normalizedBarcode = barcode.flatMap { BarcodeNormalizer.normalize($0)?.canonicalValue }
      self.categoryRawValue = category.rawValue
      self.defaultStorageLocationRawValue = defaultStorageLocation.rawValue
      self.defaultUnitRawValue = defaultUnit.rawValue
      self.defaultShelfLifeDays = defaultShelfLifeDays
      self.imageData = imageData
      self.notes = notes?.nilIfBlank
      self.createdAt = createdAt
      self.lastModifiedAt = lastModifiedAt
      self.household = household
    }

    public var category: FoodCategory {
      get { FoodCategory(rawValue: categoryRawValue) ?? .other }
      set {
        categoryRawValue = newValue.rawValue
        touch()
      }
    }

    public var defaultStorageLocation: StorageLocation {
      get { StorageLocation(rawValue: defaultStorageLocationRawValue) ?? .pantry }
      set {
        defaultStorageLocationRawValue = newValue.rawValue
        touch()
      }
    }

    public var defaultUnit: InventoryUnit {
      get { InventoryUnit(rawValue: defaultUnitRawValue) ?? .item }
      set {
        defaultUnitRawValue = newValue.rawValue
        touch()
      }
    }

    public func updateIdentity(name: String, brand: String?, barcode: String?) {
      self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
      normalizedName = name.normalizedProductName
      self.brand = brand?.nilIfBlank
      normalizedBrand = brand?.normalizedProductName.nilIfBlank
      self.barcode = barcode?.nilIfBlank
      normalizedBarcode = barcode.flatMap { BarcodeNormalizer.normalize($0)?.canonicalValue }
      touch()
    }

    public func touch(at date: Date = .now) {
      lastModifiedAt = date
    }
  }
#endif
