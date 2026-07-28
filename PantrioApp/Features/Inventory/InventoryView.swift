import PantrioCore
import SwiftData
import SwiftUI

struct InventoryView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(AppModel.self) private var appModel
  #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  #endif
  @Query(sort: \InventoryBatch.lastModifiedAt, order: .reverse) private var allBatches:
    [InventoryBatch]
  @Query private var shoppingItems: [ShoppingListItem]
  @State private var model = InventoryViewModel()
  @State private var isMovingSelection = false

  private var batches: [InventoryBatch] { model.filtered(allBatches) }
  private var selectedBatches: [InventoryBatch] {
    allBatches.filter { model.selectedIDs.contains($0.id) }
  }

  var body: some View {
    Group {
      if batches.isEmpty {
        EmptyFeatureView(
          title: "No Matching Inventory",
          message: allBatches.filter(\.isActive).isEmpty
            ? "Add your first item with a name now; details can be added later."
            : "Try changing the search or filter.",
          systemImage: "cabinet",
          actionTitle: allBatches.filter(\.isActive).isEmpty ? "Add Item" : nil,
          action: allBatches.filter(\.isActive).isEmpty ? { appModel.present(.quickEntry) } : nil
        )
      } else {
        #if os(macOS)
          if model.presentation == .list {
            InventoryTableView(
              batches: batches,
              selectedIDs: $model.selectedIDs,
              shoppingSortOrder: shoppingItems.count,
              onError: { model.errorMessage = $0.localizedDescription }
            )
          } else {
            inventoryGrid
          }
        #else
          if model.presentation == .list {
            inventoryList
          } else {
            inventoryGrid
          }
        #endif
      }
    }
    .navigationTitle("Inventory")
    .searchable(text: $model.searchText, prompt: "Name, brand, barcode, store…")
    .toolbar { inventoryToolbar }
    .sheet(isPresented: $isMovingSelection) {
      NavigationStack {
        MoveInventoryView(
          batches: selectedBatches,
          onError: { model.errorMessage = $0.localizedDescription }
        )
      }
    }
    .alert(
      "Inventory Could Not Be Updated",
      isPresented: Binding(
        get: { model.errorMessage != nil },
        set: { if !$0 { model.errorMessage = nil } }
      )
    ) {
      Button("OK", role: .cancel) { model.errorMessage = nil }
    } message: {
      Text(model.errorMessage ?? "")
    }
  }

  private var inventoryList: some View {
    List(selection: $model.selectedIDs) {
      ForEach(StorageLocation.allCases) { location in
        let locationBatches = batches.filter { $0.storageLocation == location }
        if !locationBatches.isEmpty {
          Section {
            ForEach(locationBatches) { batch in
              NavigationLink {
                InventoryDetailView(batch: batch)
              } label: {
                InventoryRow(batch: batch)
              }
              .tag(batch.id)
              .contextMenu {
                rowActions(for: batch)
              }
              .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button("Consumed", systemImage: "checkmark") {
                  perform {
                    try InventoryMutationService.consume(
                      batch, amount: batch.quantity, modelContext: modelContext)
                  }
                }
                .tint(.green)
                Button("Discard", systemImage: "trash", role: .destructive) {
                  perform {
                    try InventoryMutationService.discard(
                      batch, amount: batch.quantity, modelContext: modelContext)
                  }
                }
              }
              .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button("Shop", systemImage: "cart.badge.plus") {
                  perform {
                    try InventoryMutationService.addToShoppingList(
                      batch,
                      modelContext: modelContext,
                      sortOrder: shoppingItems.count
                    )
                  }
                }
                .tint(.blue)
              }
            }
          } header: {
            Label(location.displayName, systemImage: location.symbolName)
          }
        }
      }
    }
    .scrollContentBackground(.hidden)
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
  }

  private var inventoryGrid: some View {
    ScrollView {
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 14)], spacing: 14) {
        ForEach(batches) { batch in
          NavigationLink {
            InventoryDetailView(batch: batch)
          } label: {
            InventoryGridCard(batch: batch)
          }
          .buttonStyle(.plain)
          .contextMenu { rowActions(for: batch) }
        }
      }
      .padding()
    }
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
  }

  @ToolbarContentBuilder
  private var inventoryToolbar: some ToolbarContent {
    ToolbarItemGroup(placement: .primaryAction) {
      if !model.selectedIDs.isEmpty {
        Menu {
          Button("Move Selected", systemImage: "tray.and.arrow.up") { isMovingSelection = true }
          Button("Mark Consumed", systemImage: "checkmark.circle") {
            performBulk(reason: .consumed)
          }
          Button("Mark Discarded", systemImage: "trash", role: .destructive) {
            performBulk(reason: .discarded)
          }
        } label: {
          Label("Selected Actions", systemImage: "checkmark.circle")
        }
      }

      Menu {
        Picker("Filter", selection: $model.filter) {
          ForEach(InventorySmartFilter.allCases) { filter in
            Text(filter.displayName).tag(filter)
          }
        }
        Divider()
        Picker("Sort", selection: $model.sort) {
          ForEach(InventorySortOption.allCases) { option in
            Text(option.displayName).tag(option)
          }
        }
        #if os(iOS)
          if horizontalSizeClass == .compact {
            Divider()
            Picker("View", selection: $model.presentation) {
              ForEach(InventoryPresentation.allCases) { presentation in
                Label(presentation == .list ? "List" : "Grid", systemImage: presentation.symbolName).tag(presentation)
              }
            }
          }
        #endif
      } label: {
        Label("Filter and Sort", systemImage: "line.3.horizontal.decrease.circle")
      }

      #if os(iOS)
        if horizontalSizeClass != .compact {
          presentationPicker
        }
      #else
        presentationPicker
      #endif

      Menu {
        Button("Add Item", systemImage: "plus") { appModel.present(.quickEntry) }
        Button("Scan Barcode", systemImage: "barcode.viewfinder") {
          appModel.present(.barcode)
        }
        Button("Scan a Space", systemImage: "camera.viewfinder") {
          appModel.present(.storageScan)
        }
        Button("Import Receipt", systemImage: "doc.viewfinder") {
          appModel.present(.receipt)
        }
      } label: {
        Label("Add Inventory", systemImage: "plus")
      }
    }

    #if os(iOS)
      ToolbarItem(placement: .topBarLeading) { EditButton() }
    #endif
  }

  private var presentationPicker: some View {
    Picker("Presentation", selection: $model.presentation) {
      ForEach(InventoryPresentation.allCases) { presentation in
        Image(systemName: presentation.symbolName).tag(presentation)
      }
    }
    .pickerStyle(.segmented)
    .frame(width: 104)
  }

  @ViewBuilder
  private func rowActions(for batch: InventoryBatch) -> some View {
    Button("Mark Consumed", systemImage: "checkmark.circle") {
      perform {
        try InventoryMutationService.consume(
          batch, amount: batch.quantity, modelContext: modelContext)
      }
    }
    Button("Mark Discarded", systemImage: "trash", role: .destructive) {
      perform {
        try InventoryMutationService.discard(
          batch, amount: batch.quantity, modelContext: modelContext)
      }
    }
    Button("Duplicate", systemImage: "plus.square.on.square") {
      perform { _ = try InventoryWriter.duplicate(batch, modelContext: modelContext) }
    }
    Button("Add to Shopping List", systemImage: "cart.badge.plus") {
      perform {
        try InventoryMutationService.addToShoppingList(
          batch,
          modelContext: modelContext,
          sortOrder: shoppingItems.count
        )
      }
    }
  }

  private func perform(_ operation: () throws -> Void) {
    do { try operation() } catch { model.errorMessage = error.localizedDescription }
  }

  private func performBulk(reason: WasteReason) {
    do {
      for batch in selectedBatches {
        if reason == .consumed {
          try InventoryMutationService.consume(
            batch, amount: batch.quantity, modelContext: modelContext)
        } else {
          try InventoryMutationService.discard(
            batch, amount: batch.quantity, modelContext: modelContext)
        }
      }
      model.selectedIDs.removeAll()
    } catch {
      model.errorMessage = error.localizedDescription
    }
  }
}

#if DEBUG
  #Preview {
    NavigationStack { InventoryView() }
      .pantrioPreviewEnvironment()
  }
#endif
