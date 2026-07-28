import Foundation
import Testing

@testable import PantrioCore

@Suite("Barcode normalization and matching")
struct BarcodeTests {
  @Test("UPC-A and zero-prefixed EAN-13 match")
  func upcAndEANMatch() {
    #expect(BarcodeNormalizer.matches("012345678905", "0012345678905"))
  }

  @Test("Separators are ignored")
  func separators() {
    let result = BarcodeNormalizer.normalize("0 12345-67890 5")
    #expect(result?.digits == "012345678905")
    #expect(result?.format == .upcA)
  }

  @Test("A valid check digit is detected")
  func checkDigit() {
    #expect(BarcodeNormalizer.isValidGTIN("4006381333931"))
    #expect(!BarcodeNormalizer.isValidGTIN("4006381333932"))
  }

  @Test("Unsupported lengths are rejected")
  func invalidLength() {
    #expect(BarcodeNormalizer.normalize("12345") == nil)
  }
}
