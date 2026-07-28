import PantrioCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct DataManagementView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(StoreManager.self) private var storeManager
  @Query private var households: [Household]
  @Query private var foodItems: [FoodItem]
  @Query private var batches: [InventoryBatch]
  @Query private var shoppingItems: [ShoppingListItem]
  @Query private var stores: [Store]
  @Query private var purchases: [Purchase]
  @Query private var lineItems: [PurchaseLineItem]
  @Query private var wasteRecords: [WasteRecord]
  @State private var exportDocument = ExportFileDocument()
  @State private var exportType = UTType.json
  @State private var exportFileName = "Pantrio Backup"
  @State private var isExporting = false
  @State private var isImporting = false
  @State private var pendingBackup: PantrioBackup?
  @State private var showMergeConfirmation = false
  @State private var showPaywall = false
  @State private var message: String?

  var body: some View {
    Form {
      Section("Export") {
        Button("Export Inventory CSV") { exportInventoryCSV() }
        Button("Export Purchase History CSV") { exportPurchasesCSV() }
        Button("Create Structured Backup") { exportBackup() }
      }
      .disabled(storeManager.tier == .free)

      if storeManager.tier == .free {
        Section {
          Button {
            showPaywall = true
          } label: {
            Label("Data export is included with Pantrio Pro", systemImage: "lock")
          }
        }
      }

      Section {
        Button("Merge Pantrio Backup") {
          guard storeManager.tier == .pro else {
            showPaywall = true
            return
          }
          isImporting = true
        }
      } header: {
        Text("Import")
      } footer: {
        Text(
          "Import merges records by stable identifier and does not erase existing data. Structured backups exclude product photos and original receipt files; confirmed fields and recognized receipt text are included."
        )
      }

      Section("iCloud Backup") {
        Text(
          "When iCloud sync is enabled, SwiftData records are stored in your private CloudKit database. The structured backup above is an additional portable copy you control."
        )
        .foregroundStyle(.secondary)
      }
    }
    .formStyle(.grouped)
    .navigationTitle("Data & Backup")
    .fileExporter(
      isPresented: $isExporting,
      document: exportDocument,
      contentType: exportType,
      defaultFilename: exportFileName
    ) { result in
      if case .failure(let error) = result { message = error.localizedDescription }
    }
    .fileImporter(
      isPresented: $isImporting,
      allowedContentTypes: [.json],
      allowsMultipleSelection: false,
      onCompletion: loadBackup
    )
    .confirmationDialog(
      "Merge this backup?",
      isPresented: $showMergeConfirmation,
      titleVisibility: .visible
    ) {
      Button("Merge Backup") { mergePendingBackup() }
      Button("Cancel", role: .cancel) { pendingBackup = nil }
    } message: {
      Text(
        "Existing records are preserved. Records with new identifiers are added, and household preferences are updated from the backup."
      )
    }
    .sheet(isPresented: $showPaywall) {
      NavigationStack { PaywallView() }
        .environment(storeManager)
    }
    .alert("Data & Backup", isPresented: messageBinding) {
      Button("OK", role: .cancel) { message = nil }
    } message: {
      Text(message ?? "")
    }
  }

  private func exportInventoryCSV() {
    guard let household = households.first else { return }
    let text = CSVExporter.inventoryCSV(
      batches.map(\.snapshot), currencyCode: household.defaultCurrencyCode)
    prepareExport(Data(text.utf8), type: .commaSeparatedText, name: "Pantrio Inventory")
  }

  private func exportPurchasesCSV() {
    let text = CSVExporter.purchasesCSV(purchases.map(\.snapshot))
    prepareExport(Data(text.utf8), type: .commaSeparatedText, name: "Pantrio Purchases")
  }

  private func exportBackup() {
    guard let household = households.first else { return }
    do {
      let backup = PantrioBackupService.makeBackup(
        household: household,
        foodItems: foodItems,
        inventoryBatches: batches,
        shoppingItems: shoppingItems,
        stores: stores,
        purchases: purchases,
        wasteRecords: wasteRecords
      )
      prepareExport(try BackupCodec.encode(backup), type: .json, name: "Pantrio Backup")
    } catch {
      message = error.localizedDescription
    }
  }

  private func prepareExport(_ data: Data, type: UTType, name: String) {
    exportDocument = ExportFileDocument(data: data)
    exportType = type
    exportFileName = name
    isExporting = true
  }

  private func loadBackup(_ result: Result<[URL], Error>) {
    Task {
      do {
        guard let url = try result.get().first else { return }
        let loaded = try await ReceiptFileLoader().load(url)
        pendingBackup = try BackupCodec.decode(loaded.data)
        showMergeConfirmation = true
      } catch {
        message = error.localizedDescription
      }
    }
  }

  private func mergePendingBackup() {
    guard let backup = pendingBackup, let household = households.first else { return }
    pendingBackup = nil
    do {
      let summary = try PantrioBackupImporter.merge(
        backup,
        into: household,
        existingFoodItems: foodItems,
        existingBatches: batches,
        existingShoppingItems: shoppingItems,
        existingStores: stores,
        existingPurchases: purchases,
        existingLineItems: lineItems,
        existingWasteRecords: wasteRecords,
        modelContext: modelContext
      )
      message = summary.description
    } catch {
      message = error.localizedDescription
    }
  }

  private var messageBinding: Binding<Bool> {
    Binding {
      message != nil
    } set: { presented in
      if !presented { message = nil }
    }
  }
}
