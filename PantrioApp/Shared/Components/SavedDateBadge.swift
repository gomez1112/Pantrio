import PantrioCore
import SwiftUI

struct SavedDateBadge: View {
  let date: Date?
  let kind: ExpirationDateKind
  var now: Date = .now

  var body: some View {
    if let date {
      let bucket = ExpirationRules.bucket(for: date, now: now, useSoonDays: 3, calendar: .current)
      Label(date.savedDateDescription(relativeTo: now), systemImage: symbol(for: bucket))
        .font(.caption)
        .foregroundStyle(style(for: bucket))
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(style(for: bucket).opacity(0.1), in: .capsule)
        .accessibilityLabel("\(kind.displayName), \(date.formatted(date: .long, time: .omitted))")
    } else {
      Label("No saved date", systemImage: "calendar.badge.questionmark")
        .font(.caption)
        .foregroundStyle(.secondary)
    }
  }

  private func symbol(for bucket: ExpirationBucket) -> String {
    switch bucket {
    case .pastSavedDate: "calendar.badge.exclamationmark"
    case .today: "calendar"
    case .useSoon: "clock"
    case .later: "calendar.badge.checkmark"
    case .missingDate: "calendar.badge.questionmark"
    }
  }

  private func style(for bucket: ExpirationBucket) -> Color {
    switch bucket {
    case .pastSavedDate: .red
    case .today, .useSoon: .orange
    case .later: .secondary
    case .missingDate: .secondary
    }
  }
}
