import PantrioCore
import SwiftData

@MainActor
enum BarcodeHistoryService {
  static func record(
    rawValue: String,
    matchedItem: FoodItem,
    household: Household,
    tier: EntitlementTier,
    existingRecords: [BarcodeScanRecord],
    modelContext: ModelContext
  ) throws {
    guard let normalized = BarcodeNormalizer.normalize(rawValue) else { return }
    let record = BarcodeScanRecord(
      rawValue: rawValue,
      normalizedValue: normalized.canonicalValue,
      matchedKnownProduct: true,
      foodItemID: matchedItem.id,
      household: household
    )
    modelContext.insert(record)

    if tier == .free {
      let records = (existingRecords + [record]).sorted { $0.scannedAt > $1.scannedAt }
      for oldRecord in records.dropFirst(FreeTierLimits.barcodeHistoryRecords) {
        modelContext.delete(oldRecord)
      }
    }
    try modelContext.save()
    WidgetRefreshService.reloadAll()
  }
}
