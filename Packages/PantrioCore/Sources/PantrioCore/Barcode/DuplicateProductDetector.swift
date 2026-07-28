import Foundation

public struct ProductIdentity: Hashable, Codable, Sendable {
  public var name: String
  public var brand: String?
  public var barcode: String?

  public init(name: String, brand: String? = nil, barcode: String? = nil) {
    self.name = name
    self.brand = brand
    self.barcode = barcode
  }
}

public struct DuplicateMatch: Equatable, Sendable {
  public let itemID: UUID
  public let score: Int
  public let matchedByBarcode: Bool

  public init(itemID: UUID, score: Int, matchedByBarcode: Bool) {
    self.itemID = itemID
    self.score = score
    self.matchedByBarcode = matchedByBarcode
  }
}

public enum DuplicateProductDetector {
  public static func bestMatch(
    for candidate: ProductIdentity,
    among existing: [FoodItemSnapshot]
  ) -> DuplicateMatch? {
    if let barcode = candidate.barcode,
      let exact = existing.first(where: { BarcodeNormalizer.matches($0.barcode, barcode) })
    {
      return DuplicateMatch(itemID: exact.id, score: 100, matchedByBarcode: true)
    }

    let candidateName = candidate.name.normalizedProductName
    let candidateBrand = candidate.brand?.normalizedProductName ?? ""
    guard !candidateName.isEmpty else { return nil }

    let matches = existing.compactMap { item -> DuplicateMatch? in
      let existingName = item.name.normalizedProductName
      let existingBrand = item.brand?.normalizedProductName ?? ""
      var score = 0
      if candidateName == existingName {
        score += 80
      } else if candidateName.contains(existingName) || existingName.contains(candidateName) {
        score += 45
      }
      if !candidateBrand.isEmpty, candidateBrand == existingBrand {
        score += 20
      } else if candidateBrand.isEmpty, existingBrand.isEmpty {
        score += 10
      }
      return score >= 70
        ? DuplicateMatch(itemID: item.id, score: score, matchedByBarcode: false) : nil
    }
    return matches.max { $0.score < $1.score }
  }
}
