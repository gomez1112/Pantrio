import PantrioCore
import SwiftUI

struct StorageScanCandidateRow: View {
  let candidate: VisualFoodCandidate

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: isIncluded ? "checkmark.circle.fill" : "circle")
        .foregroundStyle(isIncluded ? Color.accentColor : Color.secondary)
        .font(.title3)
        .accessibilityHidden(true)

      FoodSymbolView(category: candidate.category, size: 36)

      VStack(alignment: .leading, spacing: 3) {
        Text(candidate.trimmedName.isEmpty ? "Unnamed item" : candidate.trimmedName)
          .font(.headline)
          .foregroundStyle(candidate.trimmedName.isEmpty ? .secondary : .primary)
          .lineLimit(1)
        HStack(spacing: 6) {
          Text(candidate.quantity.formatted(.number.precision(.fractionLength(0...2))))
          Text(candidate.quantity == 1 ? candidate.unit.displayName : candidate.unit.pluralDisplayName)
          if candidate.needsExplicitReview && !candidate.isReviewed {
            Text("Review needed")
          }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
      }

      Spacer(minLength: 8)
      confidenceBadge
    }
    .padding(.vertical, 3)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(accessibilityLabel)
  }

  private var isIncluded: Bool {
    candidate.isSelected && candidate.importAction != .skip
  }

  private var confidenceBadge: some View {
    Text(candidate.confidence.displayName)
      .font(.caption2.weight(.semibold))
      .padding(.horizontal, 7)
      .padding(.vertical, 4)
      .background(confidenceStyle.opacity(0.13), in: .capsule)
      .foregroundStyle(confidenceStyle)
  }

  private var confidenceStyle: Color {
    switch candidate.confidence {
    case .high: .green
    case .medium: .orange
    case .low: .red
    }
  }

  private var accessibilityLabel: String {
    let inclusion = isIncluded ? "included" : "not included"
    let review = candidate.needsExplicitReview && !candidate.isReviewed ? ", review needed" : ""
    return "\(candidate.trimmedName.isEmpty ? "Unnamed item" : candidate.trimmedName), \(candidate.quantity.formatted()) \(candidate.unit.displayName), \(candidate.confidence.displayName) confidence, \(inclusion)\(review)"
  }
}
