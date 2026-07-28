import PantrioCore
import SwiftData
import SwiftUI

struct InventoryAdjustmentView: View {
  let batch: InventoryBatch
  let kind: InventoryAdjustmentKind
  var onError: (Error) -> Void

  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @State private var amount: Decimal

  init(batch: InventoryBatch, kind: InventoryAdjustmentKind, onError: @escaping (Error) -> Void) {
    self.batch = batch
    self.kind = kind
    self.onError = onError
    _amount = State(initialValue: kind == .adjust ? batch.quantity : batch.quantity)
  }

  var body: some View {
    Form {
      Section {
        LabeledContent("Current") {
          QuantityText(quantity: batch.quantity, unit: batch.unit)
        }
        TextField(
          kind == .adjust ? "New quantity" : "Amount",
          value: $amount,
          format: .number.precision(.fractionLength(0...2))
        )
      }
      if kind == .discard {
        Section {
          Text(
            "Discarded items help estimate avoidable waste. Pantrio uses neutral language and does not judge the reason."
          )
          .foregroundStyle(.secondary)
        }
      }
    }
    .navigationTitle(kind.title)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      ToolbarItem(placement: .confirmationAction) {
        Button("Save") { save() }
          .disabled(
            amount < .zero || (kind != .adjust && (amount == .zero || amount > batch.quantity)))
      }
    }
  }

  private func save() {
    do {
      switch kind {
      case .consume:
        try InventoryMutationService.consume(batch, amount: amount, modelContext: modelContext)
      case .discard:
        try InventoryMutationService.discard(batch, amount: amount, modelContext: modelContext)
      case .adjust:
        try InventoryMutationService.adjust(batch, to: amount, modelContext: modelContext)
      }
      dismiss()
    } catch {
      onError(error)
    }
  }
}
