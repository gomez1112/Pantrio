#if canImport(SwiftData)
  import SwiftData

  public enum PantrioSchema {
    public static let modelTypes: [any PersistentModel.Type] = [
      Household.self,
      FoodItem.self,
      InventoryBatch.self,
      ShoppingListItem.self,
      Purchase.self,
      PurchaseLineItem.self,
      Store.self,
      WasteRecord.self,
      BarcodeScanRecord.self,
      UsageLedger.self,
    ]

    public static var schema: Schema {
      Schema(modelTypes)
    }
  }
#endif
