import Foundation
import PantrioCore

struct ProductLookupMatch: Sendable, Equatable {
  let product: FoodItemSnapshot
  let source: ProductLookupSource
}

enum ProductLookupSource: String, Sendable, Equatable {
  case local
  case external
}

protocol ProductLookupService: Sendable {
  func product(for barcode: String, knownProducts: [FoodItemSnapshot]) async -> ProductLookupMatch?
}

struct LocalProductLookupService: ProductLookupService {
  func product(for barcode: String, knownProducts: [FoodItemSnapshot]) async -> ProductLookupMatch?
  {
    guard let match = knownProducts.first(where: { BarcodeNormalizer.matches($0.barcode, barcode) })
    else {
      return nil
    }
    return ProductLookupMatch(product: match, source: .local)
  }
}
