import Foundation

public enum CSVExporter {
  public static func inventoryCSV(_ batches: [InventoryBatchSnapshot], currencyCode: String)
    -> String
  {
    var rows = [
      [
        "Item", "Brand", "Category", "Quantity", "Unit", "Location", "Purchase Date", "Saved Date",
        "Status", "Estimated Value", "Currency",
      ]
    ]
    let dateStyle = Date.ISO8601FormatStyle().year().month().day()
    for batch in batches {
      rows.append([
        batch.name,
        batch.brand ?? "",
        batch.category.displayName,
        batch.quantity.description,
        batch.unit.displayName,
        batch.storageLocation.displayName,
        batch.purchaseDate.formatted(dateStyle),
        batch.expirationDate?.formatted(dateStyle) ?? "",
        batch.status.displayName,
        batch.estimatedValue?.description ?? "",
        currencyCode,
      ])
    }
    return rows.map { $0.map(escape).joined(separator: ",") }.joined(separator: "\n")
  }

  public static func purchasesCSV(_ purchases: [PurchaseSnapshot]) -> String {
    var rows = [
      [
        "Purchase ID", "Store", "Date", "Item", "Category", "Quantity", "Unit", "Unit Price",
        "Line Total", "Currency",
      ]
    ]
    let dateStyle = Date.ISO8601FormatStyle().year().month().day()
    for purchase in purchases {
      for line in purchase.lineItems {
        rows.append([
          purchase.id.uuidString,
          purchase.storeName,
          purchase.purchaseDate.formatted(dateStyle),
          line.name,
          line.category.displayName,
          line.quantity.description,
          line.unit.displayName,
          line.unitPrice?.description ?? "",
          line.totalPrice.description,
          purchase.currencyCode,
        ])
      }
    }
    return rows.map { $0.map(escape).joined(separator: ",") }.joined(separator: "\n")
  }

  private static func escape(_ value: String) -> String {
    guard value.contains(",") || value.contains("\"") || value.contains("\n") else { return value }
    return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
  }
}
