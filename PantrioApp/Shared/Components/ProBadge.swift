import SwiftUI

struct ProBadge: View {
  var body: some View {
    Text("PRO")
      .font(.caption2.weight(.bold))
      .padding(.horizontal, 6)
      .padding(.vertical, 3)
      .background(.tint.opacity(0.15), in: .capsule)
      .foregroundStyle(.tint)
      .accessibilityLabel("Pantrio Pro feature")
  }
}
