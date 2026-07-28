#if os(macOS)
  import PantrioCore
  import SwiftUI

  struct InventoryTableView: View {
    let batches: [InventoryBatch]
    @Binding var selectedIDs: Set<UUID>
    let shoppingSortOrder: Int
    var onError: (Error) -> Void

    var body: some View {
      Table(batches, selection: $selectedIDs) {
        TableColumn("Item") { batch in
          NavigationLink {
            InventoryDetailView(batch: batch)
          } label: {
            Label(batch.displayName, systemImage: batch.category.symbolName)
          }
        }
        TableColumn("Location") { batch in
          Text(batch.storageLocation.displayName)
        }
        TableColumn("Quantity") { batch in
          QuantityText(quantity: batch.quantity, unit: batch.unit)
        }
        TableColumn("Saved Date") { batch in
          if let date = batch.expirationDate {
            Text(date, format: .dateTime.month(.abbreviated).day().year())
          } else {
            Text("—").foregroundStyle(.secondary)
          }
        }
        TableColumn("Value") { batch in
          if let value = batch.estimatedValue, let currency = batch.household?.defaultCurrencyCode {
            Text(value.formattedCurrency(code: currency))
          } else {
            Text("—").foregroundStyle(.secondary)
          }
        }
        TableColumn("Status") { batch in
          Text(batch.status.displayName)
        }
      }
      .contextMenu(forSelectionType: UUID.self) { selection in
        if selection.count == 1,
          let id = selection.first,
          let batch = batches.first(where: { $0.id == id })
        {
          InventoryActionsMenu(batch: batch, shoppingSortOrder: shoppingSortOrder, onError: onError)
        }
      } primaryAction: { selection in
        selectedIDs = selection
      }
    }
  }
#endif
