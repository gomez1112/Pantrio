import PantrioCore
import SwiftUI

struct StorageScanCompletedView: View {
  let result: VisualInventoryImportResult?
  let onDone: () -> Void
  let onViewInventory: () -> Void
  let onScanAnother: () -> Void

  var body: some View {
    ContentUnavailableView {
      Label("Inventory Updated", systemImage: "checkmark.circle.fill")
    } description: {
      Text(summary)
    } actions: {
      Button("View Inventory", action: onViewInventory)
        .buttonStyle(.borderedProminent)
        .keyboardShortcut(.defaultAction)
      Button("Scan Another Space", action: onScanAnother)
        .buttonStyle(.bordered)
      Button("Done", action: onDone)
        .buttonStyle(.bordered)
    }
  }

  private var summary: String {
    guard let result else { return "Your confirmed items were added to Pantrio." }
    let created = result.createdBatchIDs.count
    let adjusted = result.adjustedBatchIDs.count
    if created > 0, adjusted > 0 {
      return "Created \(created.formatted()) new batches and updated \(adjusted.formatted()) tracked quantities."
    }
    if adjusted > 0 {
      return "Updated \(adjusted.formatted()) tracked quantities after your review."
    }
    if created > 0 {
      return "Created \(created.formatted()) new inventory batches."
    }
    return "No inventory changes were needed."
  }
}
