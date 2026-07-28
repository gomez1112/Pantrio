import PantrioCore
import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

#if os(iOS)
  import VisionKit
#endif

struct ReceiptImportView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @Environment(StoreManager.self) private var storeManager
  @Query private var households: [Household]
  @Query(sort: \FoodItem.lastModifiedAt, order: .reverse) private var knownItems: [FoodItem]
  @Query(sort: \Store.name) private var stores: [Store]
  @Query private var ledgers: [UsageLedger]
  @State private var model = ReceiptProcessingModel()
  @State private var selectedPhoto: PhotosPickerItem?
  @State private var isShowingFileImporter = false
  @State private var isShowingScanner = false
  @State private var isSaving = false
  @State private var savedResult: ReceiptSaveResult?
  @State private var showPaywall = false
  @State private var inboxItems: [ReceiptInboxItem] = []
  @State private var processingInboxItem: ReceiptInboxItem?
  @State private var sourceError: String?
  @AppStorage("store.hasShownReceiptValuePaywall") private var hasShownReceiptValuePaywall = false

  var body: some View {
    Group {
      if let savedResult {
        successView(savedResult)
      } else {
        switch model.state {
        case .choosingSource:
          sourceChooser
        case .processing:
          processingView
        case .reviewing:
          if let reviewState = model.reviewState {
            ReceiptReviewView(
              state: reviewState,
              isSaving: isSaving,
              onCancel: model.startOver,
              onSave: saveReviewedReceipt
            )
          }
        case .failed:
          failureView
        }
      }
    }
    .navigationTitle(navigationTitle)
    .toolbar {
      if model.state != .reviewing {
        ToolbarItem(placement: .cancellationAction) {
          Button("Close") { dismiss() }
        }
      }
    }
    .fileImporter(
      isPresented: $isShowingFileImporter,
      allowedContentTypes: [.image, .pdf],
      allowsMultipleSelection: false,
      onCompletion: handleFileImport
    )
    #if os(iOS)
      .fullScreenCover(isPresented: $isShowingScanner) {
        ReceiptDocumentScannerView { pages in
          isShowingScanner = false
          process(.scannedPages(pages))
        } onCancel: {
          isShowingScanner = false
        } onFailure: { error in
          isShowingScanner = false
          sourceError = error.localizedDescription
        }
        .ignoresSafeArea()
      }
    #endif
    .sheet(isPresented: $showPaywall) {
      NavigationStack { PaywallView() }
        .environment(storeManager)
    }
    .alert("Receipt Could Not Be Opened", isPresented: sourceErrorBinding) {
      Button("OK", role: .cancel) { sourceError = nil }
    } message: {
      Text(sourceError ?? "Choose a different image or PDF.")
    }
    .task { await refreshInbox() }
    .onChange(of: selectedPhoto) { _, item in
      guard let item else { return }
      Task {
        do {
          guard let data = try await item.loadTransferable(type: Data.self) else {
            throw ReceiptSourceError.unreadableImage
          }
          process(.image(data, fileName: "Receipt Photo.jpg"))
        } catch {
          sourceError = error.localizedDescription
        }
      }
    }
    .onChange(of: model.state) { _, state in
      guard state == .reviewing,
        let review = model.reviewState,
        let household = households.first
      else { return }
      review.retainsOriginalReceipt = household.receiptRetentionPreference == .retainOriginal
    }
  }

  private var navigationTitle: String {
    if savedResult != nil { return "Receipt Saved" }
    return switch model.state {
    case .choosingSource: "Import Receipt"
    case .processing: "Processing Receipt"
    case .reviewing: "Review Receipt"
    case .failed: "Receipt Import"
    }
  }

  private var sourceChooser: some View {
    List {
      Section {
        PantrioHeroHeader(
          title: "Receipt Ledger",
          subtitle: "Import receipts from camera, photos, files, or the shared inbox, then confirm every line before saving.",
          systemImage: "doc.viewfinder",
          tint: PantrioPalette.ocean
        )
      }
      .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
      .listRowBackground(Color.clear)

      Section {
        #if os(iOS)
          Button {
            if VNDocumentCameraViewController.isSupported {
              isShowingScanner = true
            } else {
              sourceError =
                "Document scanning is not available on this device. Import a photo instead."
            }
          } label: {
            sourceRow(
              title: "Scan Paper Receipt",
              subtitle: "Camera cleanup and edge detection",
              symbol: "doc.viewfinder"
            )
          }
        #endif

        PhotosPicker(selection: $selectedPhoto, matching: .images) {
          Label {
            VStack(alignment: .leading, spacing: 4) {
              Text("Choose Receipt Photo")
              Text("Import from Photos")
                .font(.caption)
                .foregroundStyle(.secondary)
            }
          } icon: {
            Image(systemName: "photo.on.rectangle")
          }
        }

        Button {
          isShowingFileImporter = true
        } label: {
          sourceRow(
            title: "Import from Files",
            subtitle: "Choose an image or PDF",
            symbol: "folder"
          )
        }
      } header: {
        Text("Source")
      } footer: {
        Text("Recognition runs on this device. Nothing is uploaded to an external receipt service.")
      }

      if !inboxItems.isEmpty {
        Section("Shared with Pantrio") {
          ForEach(inboxItems) { item in
            Button {
              importInboxItem(item)
            } label: {
              HStack {
                Label(item.fileName, systemImage: "square.and.arrow.down")
                Spacer()
                Text(item.createdAt, format: .dateTime.month(.abbreviated).day())
                  .font(.caption)
                  .foregroundStyle(.secondary)
              }
            }
          }
        }
      }

      #if DEBUG
        Section("Development") {
          Button {
            process(.recognizedText(SampleReceipt.realisticText))
          } label: {
            sourceRow(
              title: "Use Sample Receipt",
              subtitle: "Exercise the complete review flow",
              symbol: "doc.text.magnifyingglass"
            )
          }
        }
      #endif

      Section {
        Label("Imported details always require confirmation.", systemImage: "checkmark.shield")
        Label(
          "Receipt images are retained only when you choose to keep them.",
          systemImage: "hand.raised")
      } header: {
        Text("Private by Design")
      }
    }
    #if os(macOS)
      .listStyle(.inset)
    #else
      .listStyle(.insetGrouped)
    #endif
    .scrollContentBackground(.hidden)
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
  }

  private var processingView: some View {
    VStack(spacing: 22) {
      ProgressView(value: model.progress)
        .progressViewStyle(.linear)
        .frame(maxWidth: 420)
      Image(systemName: "doc.text.magnifyingglass")
        .font(.system(size: 52))
        .foregroundStyle(.secondary)
        .symbolEffect(.pulse, options: .repeating)
      VStack(spacing: 6) {
        Text(model.stage.displayName)
          .font(.title3.bold())
        Text("The receipt will open in an editable review screen before anything is saved.")
          .multilineTextAlignment(.center)
          .foregroundStyle(.secondary)
      }
      Button("Cancel", role: .cancel) {
        model.cancelProcessing()
      }
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(model.stage.displayName), \(Int(model.progress * 100)) percent complete")
  }

  private var failureView: some View {
    ContentUnavailableView {
      Label("Receipt Needs Another Try", systemImage: "exclamationmark.triangle")
    } description: {
      Text(model.errorMessage ?? "Pantrio could not find usable receipt details.")
    } actions: {
      Button("Choose Another Receipt") { model.startOver() }
        .buttonStyle(.borderedProminent)
    }
  }

  private func successView(_ result: ReceiptSaveResult) -> some View {
    ContentUnavailableView {
      Label("Purchase Saved", systemImage: "checkmark.circle.fill")
        .foregroundStyle(.green)
    } description: {
      Text(
        "\(result.purchase.storeName) · \(result.purchase.total.formattedCurrency(code: result.purchase.currencyCode))\n\(result.createdBatches.count) inventory batch\(result.createdBatches.count == 1 ? "" : "es") created"
      )
    } actions: {
      VStack(spacing: 10) {
        Button("Import Another Receipt") {
          savedResult = nil
          model.startOver()
        }
        .buttonStyle(.borderedProminent)
        Button("Done") { dismiss() }
      }
    }
  }

  private func sourceRow(title: String, subtitle: String, symbol: String) -> some View {
    HStack(spacing: 14) {
      PantrioIconTile(systemImage: symbol, tint: PantrioPalette.ocean, size: 38, iconScale: 0.46)
      VStack(alignment: .leading, spacing: 3) {
        Text(title)
          .font(.headline)
        Text(subtitle)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer()
      Image(systemName: "chevron.right")
        .font(.caption.bold())
        .foregroundStyle(.tertiary)
    }
    .contentShape(.rect)
    .padding(.vertical, 4)
  }

  private var sourceErrorBinding: Binding<Bool> {
    Binding {
      sourceError != nil
    } set: { isPresented in
      if !isPresented { sourceError = nil }
    }
  }

  private func process(_ source: ReceiptSource) {
    let currency = households.first?.defaultCurrencyCode ?? "USD"
    model.process(source, currencyCode: currency)
  }

  private func handleFileImport(_ result: Result<[URL], Error>) {
    Task {
      do {
        guard let url = try result.get().first else { return }
        let file = try await ReceiptFileLoader().load(url)
        process(
          .document(
            file.data,
            fileName: file.fileName,
            utTypeIdentifier: file.utTypeIdentifier
          ))
      } catch {
        sourceError = error.localizedDescription
      }
    }
  }

  private func importInboxItem(_ item: ReceiptInboxItem) {
    guard let inbox = AppReceiptInbox.make() else {
      sourceError = "The shared receipt inbox is not available. Check the App Group capability."
      return
    }
    Task {
      do {
        let data = try await inbox.payload(for: item)
        processingInboxItem = item
        process(
          .document(
            data,
            fileName: item.fileName,
            utTypeIdentifier: item.utTypeIdentifier
          ))
      } catch {
        sourceError = error.localizedDescription
      }
    }
  }

  private func refreshInbox() async {
    guard let inbox = AppReceiptInbox.make() else { return }
    inboxItems = (try? await inbox.pendingItems()) ?? []
  }

  private func saveReviewedReceipt() {
    guard let household = households.first, let review = model.reviewState else {
      sourceError = "A household could not be found. Close this screen and try again."
      return
    }
    let key = UsageLedger.monthKey(for: review.purchaseDate)
    let count = ledgers.first(where: { $0.monthKey == key })?.confirmedReceiptImports ?? 0
    let usage = UsageMeter(confirmedReceiptImportsThisMonth: count)
    guard FeatureAccess.canConfirmReceipt(tier: storeManager.tier, usage: usage) else {
      showPaywall = true
      return
    }

    isSaving = true
    defer { isSaving = false }
    do {
      let result = try ReceiptPurchaseWriter.save(
        state: review,
        household: household,
        knownItems: knownItems,
        stores: stores,
        ledgers: ledgers,
        modelContext: modelContext
      )
      savedResult = result
      removeProcessedInboxItem()
      if storeManager.tier == .free, !hasShownReceiptValuePaywall {
        hasShownReceiptValuePaywall = true
        showPaywall = true
      }
    } catch {
      sourceError = error.localizedDescription
    }
  }

  private func removeProcessedInboxItem() {
    guard let item = processingInboxItem, let inbox = AppReceiptInbox.make() else { return }
    processingInboxItem = nil
    Task {
      try? await inbox.remove(item)
      await refreshInbox()
    }
  }
}

#if DEBUG
  #Preview {
    NavigationStack { ReceiptImportView() }
      .pantrioPreviewEnvironment()
  }
#endif
