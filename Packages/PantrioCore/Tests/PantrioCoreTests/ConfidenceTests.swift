import Testing

@testable import PantrioCore

@Suite("Receipt confidence scoring")
struct ConfidenceTests {
  @Test("High quality complete lines score high")
  func highScore() {
    let score = ConfidenceScorer.score(
      ocrConfidence: 0.98,
      hasDescription: true,
      hasPrice: true,
      hasQuantity: true,
      requiredOCRRepair: false,
      isBalancedAgainstUnitPrice: true
    )
    #expect(ConfidenceScorer.level(for: score) == .high)
  }

  @Test("OCR repair and missing data keep a line reviewable")
  func lowScore() {
    let score = ConfidenceScorer.score(
      ocrConfidence: 0.55,
      hasDescription: true,
      hasPrice: true,
      hasQuantity: false,
      requiredOCRRepair: true,
      isBalancedAgainstUnitPrice: false
    )
    #expect(ConfidenceScorer.level(for: score) == .low)
  }
}
