import PantrioCore
import SwiftData
import SwiftUI

struct MoveInventoryView: View {
  let batches: [InventoryBatch]
  var onError: (Error) -> Void

  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @State private var destination: StorageLocation = .pantry

  var body: some View {
    Form {
      Picker("Move to", selection: $destination) {
        ForEach(StorageLocation.allCases) { location in
          Label(location.displayName, systemImage: location.symbolName).tag(location)
        }
      }
      Text("\(batches.count.formatted()) selected item\(batches.count == 1 ? "" : "s")")
        .foregroundStyle(.secondary)
    }
    .navigationTitle("Move Inventory")
    .toolbar {
      ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      ToolbarItem(placement: .confirmationAction) {
        Button("Move") {
          do {
            try InventoryMutationService.move(
              batches: batches, to: destination, modelContext: modelContext)
            dismiss()
          } catch {
            onError(error)
          }
        }
      }
    }
  }
}
