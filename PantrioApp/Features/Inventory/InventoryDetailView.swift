import PantrioCore
import SwiftData
import SwiftUI

struct InventoryDetailView: View {
  @Bindable var batch: InventoryBatch
  @Environment(\.modelContext) private var modelContext
  @Query private var shoppingItems: [ShoppingListItem]
  @State private var errorMessage: String?

  var body: some View {
    Form {
      Section {
        HStack(spacing: 14) {
          FoodSymbolView(category: batch.category, size: 60)
          VStack(alignment: .leading) {
            Text(batch.displayName).font(.title2.weight(.semibold))
            if let brand = batch.displayBrand {
              Text(brand).foregroundStyle(.secondary)
            }
          }
        }
        .accessibilityElement(children: .combine)
      }

      Section("Inventory") {
        LabeledContent("Quantity") { QuantityText(quantity: batch.quantity, unit: batch.unit) }
        Picker(
          "Storage",
          selection: Binding(
            get: { batch.storageLocation },
            set: {
              batch.storageLocation = $0
              save()
            }
          )
        ) {
          ForEach(StorageLocation.allCases) { location in
            Text(location.displayName).tag(location)
          }
        }
        Picker(
          "Category",
          selection: Binding(
            get: { batch.category },
            set: {
              batch.category = $0
              save()
            }
          )
        ) {
          ForEach(FoodCategory.allCases) { category in
            Text(category.displayName).tag(category)
          }
        }
        LabeledContent("Status", value: batch.status.displayName)
      }

      Section("Dates") {
        LabeledContent("Purchased") {
          Text(batch.purchaseDate, format: .dateTime.month(.abbreviated).day().year())
        }
        if let expirationDate = batch.expirationDate {
          LabeledContent(batch.expirationDateKind.displayName) {
            Text(expirationDate, format: .dateTime.month(.abbreviated).day().year())
          }
          Text("This saved date is for organization and is not a food-safety guarantee.")
            .font(.caption)
            .foregroundStyle(.secondary)
        } else {
          LabeledContent("Saved date", value: "Not set")
        }
        if let openedDate = batch.openedDate {
          LabeledContent("Opened") { Text(openedDate, format: .dateTime.month().day().year()) }
        }
      }

      Section("Purchase") {
        if let store = batch.purchase?.store?.name ?? batch.purchase?.storeName.nilIfBlank {
          LabeledContent("Store", value: store)
        }
        if let value = batch.estimatedValue, let currency = batch.household?.defaultCurrencyCode {
          LabeledContent(
            "Estimated remaining value", value: value.formattedCurrency(code: currency))
        } else {
          LabeledContent("Value", value: "Not recorded")
        }
      }

      if let notes = batch.notes {
        Section("Notes") { Text(notes) }
      }

      if !batch.events.isEmpty {
        Section("History") {
          ForEach(batch.events.sorted { $0.date > $1.date }) { event in
            LabeledContent(event.reason.displayName) {
              Text(event.date, format: .dateTime.month(.abbreviated).day().year())
            }
          }
        }
      }
    }
    .formStyle(.grouped)
    .navigationTitle(batch.displayName)
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        InventoryActionsMenu(
          batch: batch,
          shoppingSortOrder: shoppingItems.count,
          onError: { errorMessage = $0.localizedDescription }
        )
      }
    }
    .alert(
      "Could Not Update Item",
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
    do {
      try modelContext.save()
      WidgetRefreshService.reloadAll()
    } catch { errorMessage = error.localizedDescription }
  }
}
