import PantrioCore
import PhotosUI
import SwiftData
import SwiftUI

struct ManualEntryView: View {
  let mode: ManualEntryMode
  var initialDraft: ManualEntryDraft = ManualEntryDraft()
  var onSaved: ((SavedInventoryResult) -> Void)?

  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @Environment(AppModel.self) private var appModel
  @Environment(StoreManager.self) private var storeManager
  @Query(sort: \FoodItem.lastModifiedAt, order: .reverse) private var knownItems: [FoodItem]
  @Query private var households: [Household]
  @Query(sort: \Store.name) private var stores: [Store]
  @Query private var batches: [InventoryBatch]
  @AppStorage("manualEntry.lastStorageLocation") private var lastStorageLocationRaw =
    StorageLocation.pantry.rawValue
  @State private var model: ManualEntryFormModel
  @State private var selectedPhoto: PhotosPickerItem?
  @FocusState private var focusedField: Field?

  private enum Field: Hashable { case name, brand, quantity, store, barcode, notes }

  init(
    mode: ManualEntryMode,
    initialDraft: ManualEntryDraft = ManualEntryDraft(),
    onSaved: ((SavedInventoryResult) -> Void)? = nil
  ) {
    self.mode = mode
    self.initialDraft = initialDraft
    self.onSaved = onSaved
    _model = State(
      initialValue: ManualEntryFormModel(
        draft: initialDraft,
        showDetails: mode == .detailed
      ))
  }

  var body: some View {
    Form {
      Section {
        PantrioHeroHeader(
          title: mode == .quick ? "Quick Add" : "Add Inventory",
          subtitle: "Save a pantry, refrigerator, or freezer item now; add purchase, barcode, and saved-date details when useful.",
          systemImage: "plus.circle",
          tint: PantrioPalette.accent
        )
      }
      .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
      .listRowBackground(Color.clear)

      recentItemsSection
      essentialsSection
      if mode == .quick {
        Section {
          Toggle("Show more details", isOn: $model.isShowingDetails)
        }
      }
      if mode == .detailed || model.isShowingDetails {
        detailsSections
      }
      if let errorMessage = model.errorMessage {
        Section {
          Label(errorMessage, systemImage: "exclamationmark.triangle")
            .foregroundStyle(.red)
        }
      }
    }
    .formStyle(.grouped)
    .scrollContentBackground(.hidden)
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
    .navigationTitle(mode == .quick ? "Quick Add" : "Add Inventory")
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancel") { dismiss() }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button("Save") { save() }
          .disabled(!model.draft.canSave || model.isSaving)
          .keyboardShortcut(.defaultAction)
      }
    }
    .interactiveDismissDisabled(model.isSaving)
    .onAppear {
      if initialDraft.storageLocation == .pantry,
        let remembered = StorageLocation(rawValue: lastStorageLocationRaw)
      {
        model.draft.storageLocation = remembered
      }
      focusedField = .name
    }
    .onChange(of: selectedPhoto) { _, item in
      guard let item else { return }
      Task {
        model.draft.photoData = try? await item.loadTransferable(type: Data.self)
      }
    }
  }

  private var recentItemsSection: some View {
    Section("Recently Used") {
      if knownItems.isEmpty {
        Text("Known products will appear here after your first save.")
          .foregroundStyle(.secondary)
      } else {
        ScrollView(.horizontal) {
          HStack(spacing: 10) {
            ForEach(knownItems.prefix(8)) { item in
              Button {
                model.applyKnownProduct(item)
              } label: {
                Label(item.name, systemImage: item.category.symbolName)
                  .lineLimit(1)
              }
              .buttonStyle(.bordered)
            }
          }
        }
        .scrollIndicators(.hidden)
      }
    }
  }

  private var essentialsSection: some View {
    Section("Essentials") {
      TextField("Item name", text: $model.draft.name)
        .focused($focusedField, equals: .name)
        .submitLabel(.next)
        .onSubmit { focusedField = .quantity }

      HStack {
        TextField(
          "Quantity", value: $model.draft.quantity,
          format: .number.precision(.fractionLength(0...2))
        )
        .focused($focusedField, equals: .quantity)
        .frame(minWidth: 80)
        Picker("Unit", selection: $model.draft.unit) {
          ForEach(InventoryUnit.allCases) { unit in
            Text(unit.displayName).tag(unit)
          }
        }
      }

      Picker("Storage", selection: $model.draft.storageLocation) {
        ForEach(StorageLocation.allCases) { location in
          Label(location.displayName, systemImage: location.symbolName).tag(location)
        }
      }

      Picker("Category", selection: $model.draft.category) {
        ForEach(FoodCategory.allCases) { category in
          Label(category.displayName, systemImage: category.symbolName).tag(category)
        }
      }
    }
  }

  @ViewBuilder
  private var detailsSections: some View {
    Section("Product") {
      TextField("Brand", text: $model.draft.brand)
        .focused($focusedField, equals: .brand)
      TextField("Barcode", text: $model.draft.barcode)
        .focused($focusedField, equals: .barcode)
        #if os(iOS)
          .keyboardType(.numberPad)
        #endif
      let photoActionTitle = model.draft.photoData == nil ? "Add Photo" : "Replace Photo"
      PhotosPicker(selection: $selectedPhoto, matching: .images) {
        Label(photoActionTitle, systemImage: "photo")
      }
    }

    Section("Purchase") {
      DatePicker("Purchase date", selection: $model.draft.purchaseDate, displayedComponents: .date)
      TextField("Store", text: $model.draft.storeName)
        .focused($focusedField, equals: .store)
      Toggle("Include price", isOn: $model.draft.hasPrice)
      if model.draft.hasPrice {
        TextField(
          "Total price", value: $model.draft.totalPrice,
          format: .number.precision(.fractionLength(0...2)))
      }
    }

    Section("Saved Date") {
      Toggle("Add a saved date", isOn: $model.draft.hasExpirationDate)
      if model.draft.hasExpirationDate {
        Picker("Date type", selection: $model.draft.expirationDateKind) {
          ForEach(ExpirationDateKind.allCases) { kind in
            Text(kind.displayName).tag(kind)
          }
        }
        DatePicker("Date", selection: $model.draft.expirationDate, displayedComponents: .date)
        Text("Saved dates help organize inventory. They are not food-safety guarantees.")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }

    Section("Stock & Notes") {
      Toggle("Set a low-stock threshold", isOn: $model.draft.hasLowStockThreshold)
      if model.draft.hasLowStockThreshold {
        TextField(
          "Low at", value: $model.draft.lowStockThreshold,
          format: .number.precision(.fractionLength(0...2)))
      }
      TextField("Notes", text: $model.draft.notes, axis: .vertical)
        .lineLimit(2...5)
        .focused($focusedField, equals: .notes)
    }
  }

  private func save() {
    guard let household = households.first else {
      model.errorMessage = "A household could not be found. Close this form and try again."
      return
    }
    let usage = UsageMeter(activeInventoryBatches: batches.filter(\.isActive).count)
    guard FeatureAccess.canAddInventoryBatch(tier: storeManager.tier, usage: usage) else {
      appModel.present(.paywall)
      return
    }

    model.isSaving = true
    defer { model.isSaving = false }
    do {
      let result = try InventoryWriter.save(
        draft: model.draft,
        household: household,
        knownItems: knownItems,
        stores: stores,
        modelContext: modelContext
      )
      lastStorageLocationRaw = model.draft.storageLocation.rawValue
      onSaved?(result)
      dismiss()
    } catch {
      model.errorMessage = error.localizedDescription
    }
  }
}

#if DEBUG
  #Preview("Quick Add") {
    NavigationStack { ManualEntryView(mode: .quick) }
      .pantrioPreviewEnvironment()
  }

  #Preview("Detailed Entry") {
    NavigationStack { ManualEntryView(mode: .detailed) }
      .pantrioPreviewEnvironment()
  }
#endif
