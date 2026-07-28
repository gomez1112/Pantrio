import Foundation
import PantrioCore

protocol StorageImageAnalyzing: Sendable {
  var mode: StorageScanAnalysisMode { get }

  func analyze(
    photos: [StorageScanPhotoInput],
    location: StorageLocation,
    knownProducts: [FoodItemSnapshot],
    progress: @escaping @Sendable (StorageScanProcessingStage) async -> Void
  ) async throws -> StorageScanAnalysis
}

struct StorageScanAnalyzerSelection: Sendable {
  let analyzer: any StorageImageAnalyzing
  let intelligenceStatus: StorageScanIntelligenceStatus
}

enum StorageImageAnalyzerFactory {
  static func make() -> StorageScanAnalyzerSelection {
    let status = StorageScanIntelligenceStatus.current
    #if canImport(FoundationModels)
      if status.supportsSceneUnderstanding {
        return StorageScanAnalyzerSelection(
          analyzer: AppleStorageImageAnalyzer(),
          intelligenceStatus: status
        )
      }
    #endif
    return StorageScanAnalyzerSelection(
      analyzer: VisionOnlyStorageImageAnalyzer(),
      intelligenceStatus: status
    )
  }
}

actor VisionOnlyStorageImageAnalyzer: StorageImageAnalyzing {
  nonisolated let mode = StorageScanAnalysisMode.visionOnly
  private let preparer = StorageScanImagePreparer()
  private let evidenceExtractor = VisionStorageEvidenceExtractor()

  func analyze(
    photos: [StorageScanPhotoInput],
    location: StorageLocation,
    knownProducts: [FoodItemSnapshot],
    progress: @escaping @Sendable (StorageScanProcessingStage) async -> Void
  ) async throws -> StorageScanAnalysis {
    await progress(.preparingImages)
    let prepared = try await preparer.prepare(photos)
    try Task.checkCancellation()

    await progress(.readingLabels)
    let evidence = try await evidenceExtractor.extract(from: prepared)
    try Task.checkCancellation()

    await progress(.matchingProducts)
    let candidates = StorageScanEvidenceCandidateBuilder.makeCandidates(
      evidence: evidence,
      knownProducts: knownProducts,
      location: location
    )
    await progress(.readyForReview)

    var warnings = [
      "Scene-level item recognition was unavailable, so these suggestions come only from visible text, barcodes, and products already known to Pantrio."
    ]
    if candidates.isEmpty {
      warnings.append(
        "No reliable matches were found. You can add a candidate manually while keeping the photos open for reference."
      )
    }
    return StorageScanAnalysis(
      mode: mode,
      candidates: candidates,
      evidence: evidence,
      warnings: warnings
    )
  }
}
