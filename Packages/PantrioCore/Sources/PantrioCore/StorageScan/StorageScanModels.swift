import Foundation

public enum StorageScanAnalysisMode: String, Codable, Sendable, Hashable {
  case appleFoundationModel
  case mixed
  case visionOnly

  public var displayName: String {
    switch self {
    case .appleFoundationModel: "On-device visual understanding"
    case .mixed: "On-device visual understanding with Vision fallback"
    case .visionOnly: "Vision text and barcode matching"
    }
  }
}

public enum StorageScanCandidateSource: String, Codable, Sendable, Hashable {
  case foundationModel
  case visionBarcode
  case visionText
  case localProductMatch
  case userAdded
}

public enum StorageScanImportAction: String, CaseIterable, Codable, Sendable, Hashable, Identifiable {
  case addSeparateBatch
  case replaceExistingQuantity
  case skip

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .addSeparateBatch: "Add as a new batch"
    case .replaceExistingQuantity: "Replace tracked quantity"
    case .skip: "Do not add"
    }
  }
}

public struct StorageScanPhotoInput: Identifiable, Hashable, Sendable {
  public let id: UUID
  public var data: Data
  public var label: String
  public var capturedAt: Date

  public init(
    id: UUID = UUID(),
    data: Data,
    label: String,
    capturedAt: Date = .now
  ) {
    self.id = id
    self.data = data
    self.label = label
    self.capturedAt = capturedAt
  }
}

public struct StorageScanTextEvidence: Hashable, Codable, Sendable {
  public var text: String
  public var confidence: Double

  public init(text: String, confidence: Double) {
    self.text = text
    self.confidence = min(max(confidence, 0), 1)
  }
}

public struct StorageScanPhotoEvidence: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var photoID: UUID
  public var photoLabel: String
  public var recognizedText: [StorageScanTextEvidence]
  public var barcodes: [String]

  public init(
    id: UUID = UUID(),
    photoID: UUID,
    photoLabel: String,
    recognizedText: [StorageScanTextEvidence] = [],
    barcodes: [String] = []
  ) {
    self.id = id
    self.photoID = photoID
    self.photoLabel = photoLabel
    self.recognizedText = recognizedText
    self.barcodes = barcodes
  }
}

public struct RawVisualFoodCandidate: Identifiable, Hashable, Sendable {
  public let id: UUID
  public var proposedName: String
  public var proposedBrand: String?
  public var barcode: String?
  public var visibleQuantity: Decimal?
  public var unitHint: String?
  public var categoryHint: String?
  public var confidenceScore: Double
  public var uncertaintyNote: String?
  public var recognizedText: [String]
  public var sourcePhotoIDs: [UUID]
  public var source: StorageScanCandidateSource
  public var isClearlyFoodOrBeverage: Bool

  public init(
    id: UUID = UUID(),
    proposedName: String,
    proposedBrand: String? = nil,
    barcode: String? = nil,
    visibleQuantity: Decimal? = nil,
    unitHint: String? = nil,
    categoryHint: String? = nil,
    confidenceScore: Double,
    uncertaintyNote: String? = nil,
    recognizedText: [String] = [],
    sourcePhotoIDs: [UUID] = [],
    source: StorageScanCandidateSource,
    isClearlyFoodOrBeverage: Bool = true
  ) {
    self.id = id
    self.proposedName = proposedName
    self.proposedBrand = proposedBrand
    self.barcode = barcode
    self.visibleQuantity = visibleQuantity
    self.unitHint = unitHint
    self.categoryHint = categoryHint
    self.confidenceScore = min(max(confidenceScore, 0), 1)
    self.uncertaintyNote = uncertaintyNote
    self.recognizedText = recognizedText
    self.sourcePhotoIDs = sourcePhotoIDs
    self.source = source
    self.isClearlyFoodOrBeverage = isClearlyFoodOrBeverage
  }
}

public struct VisualFoodCandidate: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var name: String
  public var brand: String?
  public var barcode: String?
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var category: FoodCategory
  public var storageLocation: StorageLocation
  public var confidence: ConfidenceLevel
  public var uncertaintyNote: String?
  public var recognizedText: [String]
  public var sourcePhotoIDs: [UUID]
  public var source: StorageScanCandidateSource
  public var matchedFoodItemID: UUID?
  public var existingInventoryBatchID: UUID?
  public var existingQuantity: Decimal?
  public var isQuantityEstimated: Bool
  public var isSelected: Bool
  public var isReviewed: Bool
  public var importAction: StorageScanImportAction
  public var purchaseDate: Date
  public var hasExpirationDate: Bool
  public var expirationDate: Date
  public var expirationDateKind: ExpirationDateKind
  public var notes: String

  public init(
    id: UUID = UUID(),
    name: String,
    brand: String? = nil,
    barcode: String? = nil,
    quantity: Decimal = 1,
    unit: InventoryUnit = .item,
    category: FoodCategory = .other,
    storageLocation: StorageLocation,
    confidence: ConfidenceLevel = .low,
    uncertaintyNote: String? = nil,
    recognizedText: [String] = [],
    sourcePhotoIDs: [UUID] = [],
    source: StorageScanCandidateSource,
    matchedFoodItemID: UUID? = nil,
    existingInventoryBatchID: UUID? = nil,
    existingQuantity: Decimal? = nil,
    isQuantityEstimated: Bool = true,
    isSelected: Bool = true,
    isReviewed: Bool = false,
    importAction: StorageScanImportAction = .addSeparateBatch,
    purchaseDate: Date = .now,
    hasExpirationDate: Bool = false,
    expirationDate: Date = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now,
    expirationDateKind: ExpirationDateKind = .userEstimate,
    notes: String = ""
  ) {
    self.id = id
    self.name = name
    self.brand = brand?.nilIfBlank
    self.barcode = barcode?.nilIfBlank
    self.quantity = quantity
    self.unit = unit
    self.category = category
    self.storageLocation = storageLocation
    self.confidence = confidence
    self.uncertaintyNote = uncertaintyNote?.nilIfBlank
    self.recognizedText = recognizedText
    self.sourcePhotoIDs = sourcePhotoIDs
    self.source = source
    self.matchedFoodItemID = matchedFoodItemID
    self.existingInventoryBatchID = existingInventoryBatchID
    self.existingQuantity = existingQuantity
    self.isQuantityEstimated = isQuantityEstimated
    self.isSelected = isSelected
    self.isReviewed = isReviewed
    self.importAction = importAction
    self.purchaseDate = purchaseDate
    self.hasExpirationDate = hasExpirationDate
    self.expirationDate = expirationDate
    self.expirationDateKind = expirationDateKind
    self.notes = notes
  }

  public var trimmedName: String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  public var needsExplicitReview: Bool {
    confidence == .low || isQuantityEstimated || existingInventoryBatchID != nil || trimmedName.isEmpty
  }

  public var canImport: Bool {
    guard isSelected,
      importAction != .skip,
      !trimmedName.isEmpty,
      quantity > .zero
    else { return false }
    return isReviewed
  }
}

public struct StorageScanAnalysis: Hashable, Codable, Sendable {
  public var mode: StorageScanAnalysisMode
  public var candidates: [VisualFoodCandidate]
  public var evidence: [StorageScanPhotoEvidence]
  public var warnings: [String]

  public init(
    mode: StorageScanAnalysisMode,
    candidates: [VisualFoodCandidate],
    evidence: [StorageScanPhotoEvidence] = [],
    warnings: [String] = []
  ) {
    self.mode = mode
    self.candidates = candidates
    self.evidence = evidence
    self.warnings = warnings
  }
}

public struct VisualInventoryImportCommand: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var name: String
  public var brand: String?
  public var barcode: String?
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var category: FoodCategory
  public var storageLocation: StorageLocation
  public var matchedFoodItemID: UUID?
  public var existingInventoryBatchID: UUID?
  public var action: StorageScanImportAction
  public var inventoryDate: Date
  public var expirationDate: Date?
  public var expirationDateKind: ExpirationDateKind
  public var note: String?

  public init(
    id: UUID = UUID(),
    name: String,
    brand: String? = nil,
    barcode: String? = nil,
    quantity: Decimal,
    unit: InventoryUnit,
    category: FoodCategory,
    storageLocation: StorageLocation,
    matchedFoodItemID: UUID? = nil,
    existingInventoryBatchID: UUID? = nil,
    action: StorageScanImportAction,
    inventoryDate: Date,
    expirationDate: Date? = nil,
    expirationDateKind: ExpirationDateKind = .userEstimate,
    note: String? = nil
  ) {
    self.id = id
    self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
    self.brand = brand?.nilIfBlank
    self.barcode = barcode.flatMap { BarcodeNormalizer.normalize($0)?.digits }
    self.quantity = quantity
    self.unit = unit
    self.category = category
    self.storageLocation = storageLocation
    self.matchedFoodItemID = matchedFoodItemID
    self.existingInventoryBatchID = existingInventoryBatchID
    self.action = action
    self.inventoryDate = inventoryDate
    self.expirationDate = expirationDate
    self.expirationDateKind = expirationDateKind
    self.note = note?.nilIfBlank
  }

  public init(candidate: VisualFoodCandidate) {
    self.init(
      id: candidate.id,
      name: candidate.trimmedName,
      brand: candidate.brand,
      barcode: candidate.barcode,
      quantity: candidate.quantity,
      unit: candidate.unit,
      category: candidate.category,
      storageLocation: candidate.storageLocation,
      matchedFoodItemID: candidate.matchedFoodItemID,
      existingInventoryBatchID: candidate.existingInventoryBatchID,
      action: candidate.importAction,
      inventoryDate: candidate.purchaseDate,
      expirationDate: candidate.hasExpirationDate ? candidate.expirationDate : nil,
      expirationDateKind: candidate.expirationDateKind,
      note: candidate.notes
    )
  }
}

public struct VisualInventoryImportResult: Hashable, Codable, Sendable {
  public var createdBatchIDs: [UUID]
  public var adjustedBatchIDs: [UUID]
  public var createdFoodItemIDs: [UUID]
  public var reusedFoodItemIDs: [UUID]
  public var skippedCount: Int

  public init(
    createdBatchIDs: [UUID] = [],
    adjustedBatchIDs: [UUID] = [],
    createdFoodItemIDs: [UUID] = [],
    reusedFoodItemIDs: [UUID] = [],
    skippedCount: Int = 0
  ) {
    self.createdBatchIDs = createdBatchIDs
    self.adjustedBatchIDs = adjustedBatchIDs
    self.createdFoodItemIDs = createdFoodItemIDs
    self.reusedFoodItemIDs = reusedFoodItemIDs
    self.skippedCount = skippedCount
  }

  public var importedCount: Int {
    createdBatchIDs.count + adjustedBatchIDs.count
  }
}
