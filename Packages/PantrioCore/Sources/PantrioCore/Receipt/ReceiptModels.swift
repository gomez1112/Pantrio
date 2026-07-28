import Foundation

public struct OCRTextLine: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var text: String
  public var confidence: Double
  public var sequence: Int

  public init(id: UUID = UUID(), text: String, confidence: Double = 1, sequence: Int) {
    self.id = id
    self.text = text
    self.confidence = confidence
    self.sequence = sequence
  }
}

public enum ReceiptLineKind: String, Codable, Sendable, Hashable {
  case product
  case weightedProduct
  case discount
  case fee
  case unknown
}

public struct ReceiptParsedLine: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var rawText: String
  public var rawDescription: String
  public var normalizedName: String
  public var quantity: Decimal
  public var unit: InventoryUnit
  public var unitPrice: Decimal?
  public var totalPrice: Decimal
  public var category: FoodCategory
  public var kind: ReceiptLineKind
  public var confidenceScore: Double
  public var confidenceLevel: ConfidenceLevel
  public var sourceLineIndexes: [Int]
  public var requiresReview: Bool

  public init(
    id: UUID = UUID(),
    rawText: String,
    rawDescription: String,
    normalizedName: String,
    quantity: Decimal,
    unit: InventoryUnit,
    unitPrice: Decimal?,
    totalPrice: Decimal,
    category: FoodCategory,
    kind: ReceiptLineKind,
    confidenceScore: Double,
    confidenceLevel: ConfidenceLevel,
    sourceLineIndexes: [Int],
    requiresReview: Bool
  ) {
    self.id = id
    self.rawText = rawText
    self.rawDescription = rawDescription
    self.normalizedName = normalizedName
    self.quantity = quantity
    self.unit = unit
    self.unitPrice = unitPrice
    self.totalPrice = totalPrice
    self.category = category
    self.kind = kind
    self.confidenceScore = confidenceScore
    self.confidenceLevel = confidenceLevel
    self.sourceLineIndexes = sourceLineIndexes
    self.requiresReview = requiresReview
  }
}

public struct ReceiptMetadata: Hashable, Codable, Sendable {
  public var storeName: String?
  public var purchaseDate: Date?
  public var subtotal: Decimal?
  public var tax: Decimal?
  public var discounts: Decimal
  public var total: Decimal?
  public var currencyCode: String

  public init(
    storeName: String? = nil,
    purchaseDate: Date? = nil,
    subtotal: Decimal? = nil,
    tax: Decimal? = nil,
    discounts: Decimal = .zero,
    total: Decimal? = nil,
    currencyCode: String = "USD"
  ) {
    self.storeName = storeName
    self.purchaseDate = purchaseDate
    self.subtotal = subtotal
    self.tax = tax
    self.discounts = discounts
    self.total = total
    self.currencyCode = currencyCode
  }
}

public struct ReceiptDraft: Identifiable, Hashable, Codable, Sendable {
  public let id: UUID
  public var metadata: ReceiptMetadata
  public var lineItems: [ReceiptParsedLine]
  public var recognizedText: String
  public var warnings: [String]
  public var overallConfidence: Double
  public var requiresReview: Bool

  public init(
    id: UUID = UUID(),
    metadata: ReceiptMetadata,
    lineItems: [ReceiptParsedLine],
    recognizedText: String,
    warnings: [String],
    overallConfidence: Double,
    requiresReview: Bool
  ) {
    self.id = id
    self.metadata = metadata
    self.lineItems = lineItems
    self.recognizedText = recognizedText
    self.warnings = warnings
    self.overallConfidence = overallConfidence
    self.requiresReview = requiresReview
  }
}

public enum ReceiptProcessingStage: String, CaseIterable, Codable, Sendable, Hashable, Identifiable
{
  case preparingImage
  case recognizingText
  case extractingMetadata
  case parsingLineItems
  case normalizingProducts
  case scoringConfidence
  case readyForReview

  public var id: String { rawValue }

  public var displayName: String {
    switch self {
    case .preparingImage: "Preparing receipt"
    case .recognizingText: "Recognizing text"
    case .extractingMetadata: "Finding store and totals"
    case .parsingLineItems: "Finding purchased items"
    case .normalizingProducts: "Cleaning item names"
    case .scoringConfidence: "Checking confidence"
    case .readyForReview: "Ready for review"
    }
  }
}

public enum ReceiptParsingError: Error, Equatable, Sendable {
  case noRecognizedText
  case noUsableContent
}
