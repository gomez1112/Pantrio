import Foundation

public enum ConfidenceScorer {
  public static func score(
    ocrConfidence: Double,
    hasDescription: Bool,
    hasPrice: Bool,
    hasQuantity: Bool,
    requiredOCRRepair: Bool,
    isBalancedAgainstUnitPrice: Bool
  ) -> Double {
    var value = min(max(ocrConfidence, 0), 1) * 0.55
    value += hasDescription ? 0.15 : 0
    value += hasPrice ? 0.15 : 0
    value += hasQuantity ? 0.05 : 0
    value += isBalancedAgainstUnitPrice ? 0.10 : 0
    value -= requiredOCRRepair ? 0.12 : 0
    return min(max(value, 0), 1)
  }

  public static func level(for score: Double) -> ConfidenceLevel {
    switch score {
    case 0.82...: .high
    case 0.58...: .medium
    default: .low
    }
  }

  public static func overall(lines: [ReceiptParsedLine], metadataFieldsFound: Int) -> Double {
    guard !lines.isEmpty else { return 0 }
    let lineAverage = lines.reduce(0.0) { $0 + $1.confidenceScore } / Double(lines.count)
    let metadataScore = min(Double(metadataFieldsFound) / 5.0, 1)
    return (lineAverage * 0.75) + (metadataScore * 0.25)
  }
}
