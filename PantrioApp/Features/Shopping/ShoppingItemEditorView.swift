import PantrioCore
import SwiftData
import SwiftUI

struct ShoppingItemEditorView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @Query private var households: [Household]
  @Query(sort: \Store.name) private var stores: [Store]
  @Query private var existingItems: [ShoppingListItem]

  @State private var name = ""
  @State private var quantity: Decimal = 1
  @State private var unit: InventoryUnit = .item
  @State private var category: FoodCategory = .other
  @State private var hasEstimatedPrice = false
  @State private var estimatedPrice: Decimal = .zero
  @State private var note = ""
  @State private var selectedStoreID: UUID?
  @State private var errorMessage: String?
  @FocusState private var nameFocused: Bool

  var body: some View {
    Form {
      Section("Item") {
        TextField("Name", text: $name)
          .focused($nameFocused)
        HStack {
          TextField("Quantity", value: $quantity, format: .number.precision(.fractionLength(0...2)))
          Picker("Unit", selection: $unit) {
            ForEach(InventoryUnit.allCases) { Text($0.displayName).tag($0) }
          }
        }
        Picker("Category", selection: $category) {
          ForEach(FoodCategory.allCases) { category in
            Label(category.displayName, systemImage: category.symbolName).tag(category)
          }
        }
      }
      Section("Planning") {
        Picker("Target store", selection: $selectedStoreID) {
          Text("Any store").tag(UUID?.none)
          ForEach(stores) { store in Text(store.name).tag(Optional(store.id)) }
        }
        Toggle("Add estimated price", isOn: $hasEstimatedPrice)
        if hasEstimatedPrice {
          TextField(
            "Estimated price", value: $estimatedPrice,
            format: .number.precision(.fractionLength(0...2)))
        }
        TextField("Note", text: $note, axis: .vertical)
          .lineLimit(1...4)
      }
    }
    .navigationTitle("Add Shopping Item")
    .toolbar {
      ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      ToolbarItem(placement: .confirmationAction) {
        Button("Add") { save() }
          .disabled(
            name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
              || quantity <= .zero
              || (hasEstimatedPrice && estimatedPrice < .zero)
          )
          .keyboardShortcut(.defaultAction)
      }
    }
    .onAppear { nameFocused = true }
    .alert(
      "Could Not Add Item",
      isPresented: Binding(
        get: { errorMessage != nil },
        set: { if !$0 { errorMessage = nil } }
      )
    ) {
      Button("OK", role: .cancel) { errorMessage = nil }
    } message: {
      Text(errorMessage ?? "")
    }
  }

  private func save() {
    guard let household = households.first else { return }
    do {
      try ShoppingService.add(
        name: name.trimmingCharacters(in: .whitespacesAndNewlines),
        quantity: quantity,
        unit: unit,
        category: category,
        estimatedPrice: hasEstimatedPrice ? estimatedPrice : nil,
        note: note.nilIfBlank,
        targetStore: stores.first(where: { $0.id == selectedStoreID }),
        household: household,
        sortOrder: existingItems.count,
        modelContext: modelContext
      )
      dismiss()
    } catch {
      errorMessage = error.localizedDescription
    }
  }
}
