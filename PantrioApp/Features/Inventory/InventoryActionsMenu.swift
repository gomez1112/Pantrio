import PantrioCore
import SwiftData
import SwiftUI

struct InventoryActionsMenu: View {
  let batch: InventoryBatch
  let shoppingSortOrder: Int
  var onError: (Error) -> Void

  @Environment(\.modelContext) private var modelContext
  @State private var adjustmentKind: InventoryAdjustmentKind?
  @State private var isMoving = false

  var body: some View {
    Menu {
      Button("Mark Consumed", systemImage: "checkmark.circle") {
        adjustmentKind = .consume
      }
      Button("Mark Discarded", systemImage: "trash") {
        adjustmentKind = .discard
      }
      Button("Adjust Quantity", systemImage: "plusminus") {
        adjustmentKind = .adjust
      }
      Button("Move", systemImage: "tray.and.arrow.up") {
        isMoving = true
      }
      Button("Duplicate", systemImage: "plus.square.on.square") {
        perform { _ = try InventoryWriter.duplicate(batch, modelContext: modelContext) }
      }
      Button("Add to Shopping List", systemImage: "cart.badge.plus") {
        perform {
          try InventoryMutationService.addToShoppingList(
            batch,
            modelContext: modelContext,
            sortOrder: shoppingSortOrder
          )
        }
      }
    } label: {
      Label("Actions", systemImage: "ellipsis.circle")
    }
    .sheet(item: $adjustmentKind) { kind in
      NavigationStack {
        InventoryAdjustmentView(batch: batch, kind: kind, onError: onError)
      }
    }
    .sheet(isPresented: $isMoving) {
      NavigationStack {
        MoveInventoryView(batches: [batch], onError: onError)
      }
    }
  }

  private func perform(_ operation: () throws -> Void) {
    do { try operation() } catch { onError(error) }
  }
}

enum InventoryAdjustmentKind: String, Identifiable {
  case consume
  case discard
  case adjust

  var id: String { rawValue }
  var title: String {
    switch self {
    case .consume: "Mark Consumed"
    case .discard: "Mark Discarded"
    case .adjust: "Adjust Quantity"
    }
  }
}
