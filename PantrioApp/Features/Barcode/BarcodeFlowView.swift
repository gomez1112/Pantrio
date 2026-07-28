import PantrioCore
import SwiftData
import SwiftUI

struct BarcodeFlowView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL
  @Environment(\.modelContext) private var modelContext
  @Environment(StoreManager.self) private var storeManager
  @Query(sort: \FoodItem.lastModifiedAt, order: .reverse) private var knownItems: [FoodItem]
  @Query private var households: [Household]
  @Query(sort: \BarcodeScanRecord.scannedAt, order: .reverse) private var history:
    [BarcodeScanRecord]
  @State private var model = BarcodeFlowModel()
  @State private var didPrepare = false

  var body: some View {
    NavigationStack {
      Group {
        switch model.phase {
        case .preparing:
          ContentUnavailableView {
            Label("Preparing Camera", systemImage: "barcode.viewfinder")
          } description: {
            Text("Camera access is requested only while scanning.")
          }
          .task { await prepareOnce() }

        case .scanning:
          scannerContent

        case .permissionDenied:
          permissionDeniedContent

        case .unavailable(let message):
          manualEntryContent(message: message)

        case .confirming:
          Color.clear
        }
      }
      .navigationTitle("Scan Barcode")
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Close") { dismiss() }
        }
      }
      .navigationDestination(isPresented: confirmationBinding) {
        ManualEntryView(mode: .detailed, initialDraft: model.draft) { result in
          recordHistory(for: result)
          if model.repeatScanning {
            model.scanAgain()
          } else {
            dismiss()
          }
        }
        .navigationTitle(model.matchedKnownProduct ? "Confirm Known Product" : "Confirm Product")
      }
      .alert("Barcode Could Not Be Used", isPresented: errorBinding) {
        Button("OK", role: .cancel) { model.errorMessage = nil }
      } message: {
        Text(model.errorMessage ?? "Try entering the digits manually.")
      }
    }
  }

  @ViewBuilder
  private var scannerContent: some View {
    #if os(iOS)
      ZStack(alignment: .bottom) {
        LiveBarcodeScannerView { rawValue in
          Task { await model.recognize(rawValue, knownItems: knownItems) }
        } onUnavailable: { message in
          model.phase = .unavailable(message)
        }
        .ignoresSafeArea(edges: .bottom)

        VStack(spacing: 12) {
          Label("Place one barcode inside the view", systemImage: "viewfinder")
            .font(.headline)
          repeatScanningToggle
          manualBarcodeField
        }
        .padding()
        .background(.regularMaterial, in: .rect(cornerRadius: 18))
        .padding()
      }
    #else
      manualEntryContent(
        message: "Live camera scanning is available on supported iPhone and iPad devices.")
    #endif
  }

  private var permissionDeniedContent: some View {
    ContentUnavailableView {
      Label("Camera Access Is Off", systemImage: "camera.fill")
    } description: {
      Text("Allow camera access in Settings, or enter the barcode manually.")
    } actions: {
      #if os(iOS)
        Button("Open Settings") {
          if let url = URL(string: "app-settings:") { openURL(url) }
        }
        .buttonStyle(.borderedProminent)
      #endif
      manualBarcodeField
        .frame(maxWidth: 420)
    }
  }

  private func manualEntryContent(message: String) -> some View {
    ContentUnavailableView {
      Label("Enter Barcode", systemImage: "barcode")
    } description: {
      Text(message)
    } actions: {
      VStack(spacing: 12) {
        manualBarcodeField
        repeatScanningToggle
      }
      .frame(maxWidth: 420)
    }
  }

  private var repeatScanningToggle: some View {
    Toggle(isOn: $model.repeatScanning) {
      Text("Scan another after saving")
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  private var manualBarcodeField: some View {
    HStack {
      TextField("UPC or EAN", text: $model.manualBarcode)
        .textFieldStyle(.roundedBorder)
        #if os(iOS)
          .keyboardType(.numberPad)
        #endif
        .accessibilityLabel("Barcode number")
      Button("Continue") {
        Task { await model.recognize(model.manualBarcode, knownItems: knownItems) }
      }
      .buttonStyle(.borderedProminent)
      .disabled(model.manualBarcode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
  }

  private var confirmationBinding: Binding<Bool> {
    Binding {
      model.phase == .confirming
    } set: { isPresented in
      if !isPresented, model.phase == .confirming {
        model.phase =
          DataScannerSupport.isSupported
          ? .scanning : .unavailable("Enter another barcode manually.")
      }
    }
  }

  private var errorBinding: Binding<Bool> {
    Binding {
      model.errorMessage != nil
    } set: { isPresented in
      if !isPresented { model.errorMessage = nil }
    }
  }

  private func prepareOnce() async {
    guard !didPrepare else { return }
    didPrepare = true
    await model.prepareCamera()
  }

  private func recordHistory(for result: SavedInventoryResult) {
    guard let household = households.first else { return }
    do {
      try BarcodeHistoryService.record(
        rawValue: result.foodItem.barcode ?? model.draft.barcode,
        matchedItem: result.foodItem,
        household: household,
        tier: storeManager.tier,
        existingRecords: history,
        modelContext: modelContext
      )
    } catch {
      model.errorMessage = "The product was saved, but barcode history could not be updated."
    }
  }
}

#if DEBUG
  #Preview {
    BarcodeFlowView()
      .pantrioPreviewEnvironment()
  }
#endif
