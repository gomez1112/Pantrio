import PantrioCore
import SwiftData
import SwiftUI

struct ShoppingCheckoutView: View {
  let items: [ShoppingListItem]

  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @Query private var households: [Household]
  @Query(sort: \Store.name) private var stores: [Store]

  @State private var storeName = ""
  @State private var purchaseDate = Date.now
  @State private var tax: Decimal = .zero
  @State private var discounts: Decimal = .zero
  @State private var addToInventory = true
  @State private var storageLocation: StorageLocation = .pantry
  @State private var errorMessage: String?

  private var subtotal: Decimal { items.compactMap(\.estimatedPrice).reduce(.zero, +) }
  private var total: Decimal {
    PurchaseRules.calculatedTotal(subtotal: subtotal, tax: tax, discounts: discounts)
  }
  private var currencyCode: String { households.first?.defaultCurrencyCode ?? "USD" }
  private var canSave: Bool {
    !items.isEmpty
      && items.allSatisfy {
        $0.requestedQuantity > .zero && ($0.estimatedPrice.map { $0 >= .zero } ?? true)
      }
      && subtotal >= .zero
      && tax >= .zero
      && discounts >= .zero
      && total >= .zero
  }

  var body: some View {
    Form {
      Section {
        TextField("Store", text: $storeName)
        DatePicker("Date", selection: $purchaseDate, displayedComponents: .date)
        LabeledContent("Estimated subtotal", value: subtotal.formattedCurrency(code: currencyCode))
        TextField("Tax", value: $tax, format: .number.precision(.fractionLength(0...2)))
        TextField("Discounts", value: $discounts, format: .number.precision(.fractionLength(0...2)))
        LabeledContent("Total", value: total.formattedCurrency(code: currencyCode))
      } header: {
        Text("Purchase")
      } footer: {
        Text(
          "Enter tax and discounts as positive amounts. Discounts are subtracted from the total.")
      }

      Section {
        ForEach(items) { item in
          LabeledContent(item.name) {
            if let price = item.estimatedPrice {
              Text(price.formattedCurrency(code: currencyCode))
            } else {
              Text("No price").foregroundStyle(.secondary)
            }
          }
        }
      } header: {
        Text("Completed Items")
      }

      Section {
        Toggle("Add these items to inventory", isOn: $addToInventory)
        if addToInventory {
          Picker("Fallback location", selection: $storageLocation) {
            ForEach(StorageLocation.allCases) { location in
              Text(location.displayName).tag(location)
            }
          }
          Text(
            "Known products use their saved default location. Items without one use this fallback."
          )
          .font(.caption)
          .foregroundStyle(.secondary)
        }
      } header: {
        Text("Inventory")
      }
    }
    .navigationTitle("Complete Shopping")
    .toolbar {
      ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
      ToolbarItem(placement: .confirmationAction) {
        Button("Save Purchase") { save() }
          .disabled(!canSave)
          .keyboardShortcut(.defaultAction)
      }
    }
    .alert(
      "Could Not Save Purchase",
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
      _ = try ShoppingService.createPurchase(
        from: items,
        storeName: storeName,
        purchaseDate: purchaseDate,
        tax: tax,
        discounts: discounts,
        addToInventory: addToInventory,
        defaultStorageLocation: storageLocation,
        household: household,
        knownStores: stores,
        modelContext: modelContext
      )
      dismiss()
    } catch {
      errorMessage = error.localizedDescription
    }
  }
}
