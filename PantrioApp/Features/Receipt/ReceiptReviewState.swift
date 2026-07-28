import Foundation
import Observation
import PantrioCore

struct ReceiptReviewLine: Identifiable, Hashable {
  let id: UUID
  var rawText: String
  var name: String
  var quantity: Decimal
  var unit: InventoryUnit
  var unitPrice: Decimal?
  var totalPrice: Decimal
  var category: FoodCategory
  var kind: ReceiptLineKind
  var confidenceScore: Double
  var confidenceLevel: ConfidenceLevel
  var included: Bool
  var addToInventory: Bool
  var storageLocation: StorageLocation
  var hasExpirationDate: Bool
  var expirationDate: Date
  var expirationDateKind: ExpirationDateKind

  init(parsed: ReceiptParsedLine) {
    id = parsed.id
    rawText = parsed.rawText
    name = parsed.normalizedName
    quantity = parsed.quantity
    unit = parsed.unit
    unitPrice = parsed.unitPrice
    totalPrice = parsed.totalPrice
    category = parsed.category
    kind = parsed.kind
    confidenceScore = parsed.confidenceScore
    confidenceLevel = parsed.confidenceLevel
    included = true
    addToInventory = parsed.kind == .product || parsed.kind == .weightedProduct
    storageLocation = Self.defaultLocation(for: parsed.category)
    hasExpirationDate = false
    expirationDate = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now
    expirationDateKind = .userEstimate
  }

  var canAddToInventory: Bool {
    kind == .product || kind == .weightedProduct
  }

  var needsAttention: Bool {
    confidenceLevel != .high || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  private static func defaultLocation(for category: FoodCategory) -> StorageLocation {
    switch category {
    case .dairy, .meat, .produce, .seafood: .refrigerator
    case .frozen: .freezer
    default: .pantry
    }
  }
}

@MainActor
@Observable
final class ReceiptReviewState {
  var storeName: String
  var purchaseDate: Date
  var subtotal: Decimal
  var tax: Decimal
  var discounts: Decimal
  var total: Decimal
  var currencyCode: String
  var lines: [ReceiptReviewLine]
  var warnings: [String]
  var recognizedText: String
  var overallConfidence: Double
  var retainsOriginalReceipt: Bool
  let artifact: PreparedReceiptArtifact

  init(draft: ReceiptDraft, artifact: PreparedReceiptArtifact) {
    storeName = draft.metadata.storeName ?? ""
    purchaseDate = draft.metadata.purchaseDate ?? .now
    subtotal = draft.metadata.subtotal ?? .zero
    tax = draft.metadata.tax ?? .zero
    discounts = draft.metadata.discounts
    total = draft.metadata.total ?? .zero
    currencyCode = draft.metadata.currencyCode
    lines = draft.lineItems.map(ReceiptReviewLine.init)
    warnings = draft.warnings
    recognizedText = draft.recognizedText
    overallConfidence = draft.overallConfidence
    retainsOriginalReceipt = false
    self.artifact = artifact
  }

  var includedLines: [ReceiptReviewLine] {
    lines.filter(\.included)
  }

  var lowConfidenceCount: Int {
    includedLines.filter(\.needsAttention).count
  }

  var calculatedSubtotal: Decimal {
    let value =
      includedLines
      .filter { $0.kind != .discount }
      .reduce(.zero) { $0 + $1.totalPrice.magnitudeValue }
    return DecimalSupport.rounded(value, scale: 2)
  }

  var calculatedDiscounts: Decimal {
    let value =
      includedLines
      .filter { $0.kind == .discount }
      .reduce(.zero) { $0 + $1.totalPrice.magnitudeValue }
    return DecimalSupport.rounded(value, scale: 2)
  }

  var calculatedTotal: Decimal {
    PurchaseRules.calculatedTotal(subtotal: subtotal, tax: tax, discounts: discounts)
  }

  var canSave: Bool {
    guard !storeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
      !includedLines.isEmpty,
      subtotal >= .zero,
      tax >= .zero,
      discounts >= .zero,
      total >= .zero,
      calculatedTotal >= .zero
    else { return false }

    return includedLines.allSatisfy { line in
      guard !line.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        return false
      }
      guard line.canAddToInventory else { return true }
      return line.quantity > .zero && line.totalPrice >= .zero
    }
  }

  func useCalculatedAmounts() {
    subtotal = calculatedSubtotal
    discounts = calculatedDiscounts
    total = calculatedTotal
  }

  func remove(_ id: UUID) {
    lines.removeAll { $0.id == id }
  }

  func mergeWithPrevious(_ id: UUID) {
    guard let index = lines.firstIndex(where: { $0.id == id }), index > 0 else { return }
    let current = lines[index]
    lines[index - 1].rawText += " \(current.rawText)"
    lines[index - 1].name = "\(lines[index - 1].name) \(current.name)"
      .trimmingCharacters(in: .whitespacesAndNewlines)
    lines[index - 1].totalPrice += current.totalPrice
    lines[index - 1].confidenceScore = min(
      lines[index - 1].confidenceScore, current.confidenceScore)
    lines[index - 1].confidenceLevel = ConfidenceScorer.level(for: lines[index - 1].confidenceScore)
    lines.remove(at: index)
  }
}
