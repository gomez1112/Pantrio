import Foundation
import Observation
import PantrioCore
import SwiftData

@MainActor
@Observable
final class StorageScanFlowModel {
  enum State: Equatable {
    case choosingPhotos
    case analyzing
    case reviewing
    case saved
    case failed
  }

  static let photoLimit = 8

  var state: State = .choosingPhotos
  var location: StorageLocation = .refrigerator
  var photos: [StorageScanPhotoInput] = []
  var candidates: [VisualFoodCandidate] = []
  var evidence: [StorageScanPhotoEvidence] = []
  var warnings: [String] = []
  var analysisMode: StorageScanAnalysisMode?
  var processingStage: StorageScanProcessingStage = .preparingImages
  var errorMessage: String?
  var selectedCandidateID: UUID?
  var importResult: VisualInventoryImportResult?
  var isImporting = false

  let intelligenceStatus: StorageScanIntelligenceStatus

  private let analyzer: any StorageImageAnalyzing
  private var processingTask: Task<Void, Never>?

  init(selection: StorageScanAnalyzerSelection = StorageImageAnalyzerFactory.make()) {
    analyzer = selection.analyzer
    intelligenceStatus = selection.intelligenceStatus
  }

  isolated deinit {
    processingTask?.cancel()
  }

  var remainingPhotoSlots: Int {
    max(0, Self.photoLimit - photos.count)
  }

  var canAddMorePhotos: Bool {
    remainingPhotoSlots > 0
  }

  var selectedCandidates: [VisualFoodCandidate] {
    candidates.filter { $0.isSelected && $0.importAction != .skip }
  }

  var invalidSelectedCandidates: [VisualFoodCandidate] {
    selectedCandidates.filter { !$0.canImport }
  }

  var hasInvalidSelection: Bool {
    !invalidSelectedCandidates.isEmpty
  }

  var canImport: Bool {
    !isImporting && !selectedCandidates.isEmpty && invalidSelectedCandidates.isEmpty
  }

  var selectedNewBatchCount: Int {
    selectedCandidates.filter { $0.importAction == .addSeparateBatch }.count
  }

  func addPhoto(data: Data, label: String) {
    guard remainingPhotoSlots > 0 else {
      errorMessage = "Pantrio can review up to \(Self.photoLimit) photos at a time."
      return
    }
    photos.append(
      StorageScanPhotoInput(
        data: data,
        label: uniqueLabel(label)
      )
    )
  }

  func addPhotos(_ newPhotos: [StorageScanPhotoInput]) {
    let availableSlots = remainingPhotoSlots
    for photo in newPhotos.prefix(availableSlots) {
      photos.append(
        StorageScanPhotoInput(
          id: photo.id,
          data: photo.data,
          label: uniqueLabel(photo.label),
          capturedAt: photo.capturedAt
        )
      )
    }
    if newPhotos.count > availableSlots {
      errorMessage = "Only the first \(availableSlots.formatted()) selected photos were added."
    }
  }

  func removePhoto(id: UUID) {
    photos.removeAll { $0.id == id }
  }

  func startAnalysis(
    knownProducts: [FoodItemSnapshot],
    activeInventory: [InventoryBatchSnapshot]
  ) {
    guard !photos.isEmpty else {
      errorMessage = StorageScanError.noPhotos.localizedDescription
      return
    }

    processingTask?.cancel()
    state = .analyzing
    processingStage = .preparingImages
    errorMessage = nil
    warnings = []
    candidates = []
    evidence = []
    analysisMode = nil
    importResult = nil

    let photosToAnalyze = photos
    let selectedLocation = location
    let analyzer = analyzer

    processingTask = Task { [weak self] in
      guard let self else { return }
      do {
        let analysis = try await analyzer.analyze(
          photos: photosToAnalyze,
          location: selectedLocation,
          knownProducts: knownProducts
        ) { [weak self] stage in
          await MainActor.run {
            self?.processingStage = stage
          }
        }
        try Task.checkCancellation()

        let reconciled = StorageScanInventoryReconciler.attachExistingInventory(
          to: analysis.candidates,
          activeInventory: activeInventory
        )
        self.candidates = reconciled
        self.evidence = analysis.evidence
        self.warnings = analysis.warnings
        self.analysisMode = analysis.mode
        self.selectedCandidateID = reconciled.first?.id
        self.processingTask = nil
        self.state = .reviewing
      } catch is CancellationError {
        self.processingTask = nil
        self.state = .choosingPhotos
      } catch {
        self.processingTask = nil
        self.errorMessage = error.localizedDescription
        self.state = .failed
      }
    }
  }

  func cancelAnalysis() {
    processingTask?.cancel()
    processingTask = nil
    state = .choosingPhotos
  }

  func returnToCapture() {
    startOver(keepingPhotos: true)
  }

  func addMissedItem() {
    let candidate = VisualFoodCandidate(
      name: "",
      quantity: 1,
      unit: .item,
      category: .other,
      storageLocation: location,
      confidence: .high,
      uncertaintyNote: "Added manually during photo review.",
      source: .userAdded,
      isQuantityEstimated: false,
      isSelected: true,
      isReviewed: false
    )
    candidates.append(candidate)
    selectedCandidateID = candidate.id
  }

  func importReviewedItems(
    modelContainer: ModelContainer,
    householdID: UUID?
  ) async {
    guard canImport else {
      errorMessage = StorageScanError.noSelectedItems.localizedDescription
      return
    }

    isImporting = true
    errorMessage = nil
    defer { isImporting = false }

    do {
      let result = try await StorageScanInventoryWriter.save(
        candidates: candidates,
        householdID: householdID,
        modelContainer: modelContainer
      )
      importResult = result
      // Storage photos and OCR evidence are transient and are not retained after confirmation.
      photos.removeAll(keepingCapacity: false)
      evidence.removeAll(keepingCapacity: false)
      state = .saved
    } catch {
      errorMessage = error.localizedDescription
    }
  }

  func startOver(keepingPhotos: Bool = false) {
    processingTask?.cancel()
    processingTask = nil
    if !keepingPhotos { photos.removeAll(keepingCapacity: false) }
    candidates = []
    evidence = []
    warnings = []
    analysisMode = nil
    selectedCandidateID = nil
    importResult = nil
    errorMessage = nil
    isImporting = false
    state = .choosingPhotos
  }

  private func uniqueLabel(_ proposed: String) -> String {
    let trimmed = proposed.trimmingCharacters(in: .whitespacesAndNewlines)
    let base = trimmed.isEmpty ? "Storage photo" : trimmed
    let existing = Set(photos.map(\.label))
    guard existing.contains(base) else { return base }
    var suffix = 2
    while existing.contains("\(base) \(suffix)") { suffix += 1 }
    return "\(base) \(suffix)"
  }
}

#if DEBUG
  extension StorageScanFlowModel {
    static func reviewPreview() -> StorageScanFlowModel {
      let model = StorageScanFlowModel()
      model.location = .refrigerator
      model.analysisMode = .appleFoundationModel
      model.warnings = [
        "Photo suggestions can miss hidden or unclear items. Confirm every selected name and quantity before saving."
      ]
      model.candidates = [
        VisualFoodCandidate(
          name: "Whole Milk",
          brand: "Market Dairy",
          quantity: 1,
          unit: .carton,
          category: .dairy,
          storageLocation: .refrigerator,
          confidence: .high,
          recognizedText: ["WHOLE MILK"],
          sourcePhotoIDs: [UUID()],
          source: .foundationModel,
          isQuantityEstimated: false,
          isSelected: true,
          isReviewed: true
        ),
        VisualFoodCandidate(
          name: "Greek Yogurt",
          quantity: 4,
          unit: .cup,
          category: .dairy,
          storageLocation: .refrigerator,
          confidence: .medium,
          uncertaintyNote: "One cup is partly hidden. Confirm the visible count.",
          sourcePhotoIDs: [UUID()],
          source: .foundationModel,
          isQuantityEstimated: true,
          isSelected: true,
          isReviewed: false
        ),
        VisualFoodCandidate(
          name: "Leafy greens",
          quantity: 1,
          unit: .bag,
          category: .produce,
          storageLocation: .refrigerator,
          confidence: .low,
          uncertaintyNote: "The label is not readable.",
          sourcePhotoIDs: [UUID()],
          source: .foundationModel,
          isQuantityEstimated: true,
          isSelected: false,
          isReviewed: false
        ),
      ]
      model.selectedCandidateID = model.candidates.first?.id
      model.state = .reviewing
      return model
    }
  }
#endif
