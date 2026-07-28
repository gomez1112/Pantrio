import Foundation

public enum BarcodeFormat: String, Codable, Sendable, Hashable {
  case ean8
  case upcA
  case upcE
  case ean13
  case unknown
}

public struct NormalizedBarcode: Equatable, Hashable, Codable, Sendable {
  public let canonicalValue: String
  public let digits: String
  public let format: BarcodeFormat
  public let hasValidCheckDigit: Bool

  public init(
    canonicalValue: String, digits: String, format: BarcodeFormat, hasValidCheckDigit: Bool
  ) {
    self.canonicalValue = canonicalValue
    self.digits = digits
    self.format = format
    self.hasValidCheckDigit = hasValidCheckDigit
  }
}

public enum BarcodeNormalizer {
  public static func normalize(_ input: String) -> NormalizedBarcode? {
    let digits = input.filter(\.isNumber)
    let format: BarcodeFormat
    let canonical: String

    switch digits.count {
    case 8:
      // EAN-8 and UPC-E are both eight digits. Store the digits canonically and
      // keep the format conservative when the scanner does not supply symbology.
      format = .ean8
      canonical = "GTIN8:\(digits)"
    case 12:
      format = .upcA
      canonical = "GTIN13:0\(digits)"
    case 13:
      format = .ean13
      canonical = "GTIN13:\(digits)"
    default:
      return nil
    }

    return NormalizedBarcode(
      canonicalValue: canonical,
      digits: digits,
      format: format,
      hasValidCheckDigit: isValidGTIN(digits)
    )
  }

  public static func normalize(_ input: String, format: BarcodeFormat) -> NormalizedBarcode? {
    guard var normalized = normalize(input) else { return nil }
    if format == .upcE, normalized.digits.count == 8 {
      normalized = NormalizedBarcode(
        canonicalValue: "GTIN8:\(normalized.digits)",
        digits: normalized.digits,
        format: .upcE,
        hasValidCheckDigit: normalized.hasValidCheckDigit
      )
    }
    return normalized
  }

  public static func matches(_ lhs: String?, _ rhs: String?) -> Bool {
    guard let lhs, let rhs, let left = normalize(lhs), let right = normalize(rhs) else {
      return false
    }
    return left.canonicalValue == right.canonicalValue
  }

  public static func isValidGTIN(_ digits: String) -> Bool {
    guard digits.count == 8 || digits.count == 12 || digits.count == 13,
      let checkDigit = digits.last?.wholeNumberValue
    else { return false }

    let body = digits.dropLast().reversed()
    let sum = body.enumerated().reduce(0) { partial, pair in
      let digit = pair.element.wholeNumberValue ?? 0
      return partial + digit * (pair.offset.isMultiple(of: 2) ? 3 : 1)
    }
    let calculated = (10 - (sum % 10)) % 10
    return calculated == checkDigit
  }
}
