import PantrioCore
import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

#if os(iOS)
  import UIKit
#endif

struct StorageScanView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.modelContext) private var modelContext
  @Environment(AppModel.self) private var appModel
  @Environment(StoreManager.self) private var storeManager
  @Query(sort: \FoodItem.lastModifiedAt, order: .reverse) private var foodItems: [FoodItem]
  @Query(sort: \InventoryBatch.lastModifiedAt, order: .reverse) private var batches: [InventoryBatch]
  @Query private var households: [Household]

  @State private var model: StorageScanFlowModel
  @State private var selectedPhotos: [PhotosPickerItem] = []
  @State private var isShowingFileImporter = false
  #if os(iOS)
    @State private var isShowingCamera = false
  #endif

  private let photoLoader = StorageScanPhotoLoader()

  init(model: StorageScanFlowModel = StorageScanFlowModel()) {
    _model = State(initialValue: model)
  }

  var body: some View {
    Group {
      switch model.state {
      case .choosingPhotos, .failed:
        StorageScanCaptureView(
          model: model,
          selectedPhotos: $selectedPhotos,
          onCamera: openCamera,
          onFiles: { isShowingFileImporter = true },
          onAnalyze: analyze
        )
      case .analyzing:
        StorageScanProcessingView(
          stage: model.processingStage,
          photoCount: model.photos.count,
          onCancel: model.cancelAnalysis
        )
      case .reviewing:
        StorageScanReviewView(
          model: model,
          remainingFreeSlots: remainingFreeSlots,
          onSave: save,
          onBack: model.returnToCapture
        )
      case .saved:
        StorageScanCompletedView(
          result: model.importResult,
          onDone: { dismiss() },
          onViewInventory: {
            appModel.open(.inventory)
            dismiss()
          },
          onScanAnother: { model.startOver() }
        )
      }
    }
    .navigationTitle(navigationTitle)
    .toolbar {
      if model.state != .reviewing && model.state != .saved {
        ToolbarItem(placement: .cancellationAction) {
          Button(model.state == .analyzing ? "Cancel Scan" : "Close") {
            if model.state == .analyzing {
              model.cancelAnalysis()
            } else {
              dismiss()
            }
          }
        }
      }
    }
    .fileImporter(
      isPresented: $isShowingFileImporter,
      allowedContentTypes: [.image],
      allowsMultipleSelection: true,
      onCompletion: handleFileImport
    )
    #if os(iOS)
      .fullScreenCover(isPresented: $isShowingCamera) {
        StoragePhotoCameraPicker { data in
          model.addPhoto(
            data: data,
            label: "Camera photo \(model.photos.count + 1)"
          )
        }
        .ignoresSafeArea()
      }
    #endif
    .onChange(of: selectedPhotos) { _, items in
      guard !items.isEmpty else { return }
      selectedPhotos = []
      loadPhotoPickerItems(items)
    }
    .interactiveDismissDisabled(model.state == .analyzing || model.isImporting)
    .alert("Storage Scan Needs Attention", isPresented: errorBinding) {
      Button("OK", role: .cancel) { model.errorMessage = nil }
    } message: {
      Text(model.errorMessage ?? "Review the selected items and try again.")
    }
  }

  private var navigationTitle: String {
    switch model.state {
    case .choosingPhotos, .failed: "Scan a Space"
    case .analyzing: "Finding Visible Items"
    case .reviewing: "Review Suggestions"
    case .saved: "Scan Complete"
    }
  }

  private var remainingFreeSlots: Int? {
    guard storeManager.tier == .free else { return nil }
    let usage = UsageMeter(activeInventoryBatches: scopedBatches.filter(\.isActive).count)
    return FeatureAccess.remainingFreeInventorySlots(usage: usage)
  }

  private var currentHouseholdID: UUID? {
    households.first?.id
  }

  private var scopedFoodItems: [FoodItem] {
    guard let currentHouseholdID else { return foodItems }
    return foodItems.filter { $0.household?.id == currentHouseholdID || $0.household == nil }
  }

  private var scopedBatches: [InventoryBatch] {
    guard let currentHouseholdID else { return batches }
    return batches.filter { $0.household?.id == currentHouseholdID || $0.household == nil }
  }

  private var exceedsFreeLimit: Bool {
    guard let remainingFreeSlots else { return false }
    return model.selectedNewBatchCount > remainingFreeSlots
  }

  private var errorBinding: Binding<Bool> {
    Binding {
      model.errorMessage != nil
    } set: { isPresented in
      if !isPresented { model.errorMessage = nil }
    }
  }

  private func analyze() {
    model.startAnalysis(
      knownProducts: scopedFoodItems.map(\.snapshot),
      activeInventory: scopedBatches.filter(\.isActive).map(\.snapshot)
    )
  }

  private func save() {
    if exceedsFreeLimit {
      appModel.present(.paywall)
      return
    }

    Task {
      await model.importReviewedItems(
        modelContainer: modelContext.container,
        householdID: currentHouseholdID
      )
    }
  }

  private func loadPhotoPickerItems(_ items: [PhotosPickerItem]) {
    let availableSlots = model.remainingPhotoSlots
    guard availableSlots > 0 else {
      model.errorMessage = "Pantrio can review up to \(StorageScanFlowModel.photoLimit) photos at a time."
      return
    }
    let start = model.photos.count
    let selected = Array(items.prefix(availableSlots))

    Task {
      var inputs: [StorageScanPhotoInput] = []
      inputs.reserveCapacity(selected.count)

      for (offset, item) in selected.enumerated() {
        do {
          guard let data = try await item.loadTransferable(type: Data.self), !data.isEmpty else {
            continue
          }
          inputs.append(
            StorageScanPhotoInput(
              data: data,
              label: "Shelf photo \(start + offset + 1)"
            )
          )
        } catch {
          continue
        }
      }

      model.addPhotos(inputs)
      if inputs.isEmpty {
        model.errorMessage = "The selected photos could not be opened. Try another image or import from Files."
      } else if items.count > availableSlots {
        model.errorMessage = "Only the first \(availableSlots.formatted()) selected photos were added."
      }
    }
  }

  private func handleFileImport(_ result: Result<[URL], Error>) {
    switch result {
    case .success(let urls):
      let availableSlots = model.remainingPhotoSlots
      guard availableSlots > 0 else {
        model.errorMessage = "Pantrio can review up to \(StorageScanFlowModel.photoLimit) photos at a time."
        return
      }
      let start = model.photos.count
      let selectedURLs = Array(urls.prefix(availableSlots))

      Task {
        do {
          let inputs = try await photoLoader.loadFiles(selectedURLs, startingAt: start)
          model.addPhotos(inputs)
          if urls.count > availableSlots {
            model.errorMessage = "Only the first \(availableSlots.formatted()) selected files were added."
          }
        } catch {
          model.errorMessage = error.localizedDescription
        }
      }

    case .failure(let error):
      model.errorMessage = error.localizedDescription
    }
  }

  private func openCamera() {
    #if os(iOS)
      guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
        model.errorMessage = StorageScanError.cameraUnavailable.localizedDescription
        return
      }

      Task {
        guard await CameraPermission.request() else {
          model.errorMessage = "Camera access is off. Allow camera access in Settings or import a photo instead."
          return
        }
        isShowingCamera = true
      }
    #endif
  }
}

#if DEBUG
  #Preview("Storage Scan Capture") {
    NavigationStack { StorageScanView() }
      .pantrioPreviewEnvironment()
  }

  #Preview("Storage Scan Review") {
    NavigationStack { StorageScanView(model: .reviewPreview()) }
      .pantrioPreviewEnvironment()
  }
#endif
