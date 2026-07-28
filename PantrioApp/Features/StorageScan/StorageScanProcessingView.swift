import SwiftUI

struct StorageScanProcessingView: View {
  let stage: StorageScanProcessingStage
  let photoCount: Int
  let onCancel: () -> Void

  var body: some View {
    VStack(spacing: 24) {
      Image(systemName: "viewfinder")
        .font(.system(size: 54, weight: .light))
        .symbolEffect(.pulse)
        .accessibilityHidden(true)

      VStack(spacing: 8) {
        Text(stage.title)
          .font(.title2.weight(.semibold))
          .multilineTextAlignment(.center)
        Text("Reviewing \(photoCount.formatted()) \(photoCount == 1 ? "photo" : "photos") on this device")
          .foregroundStyle(.secondary)
      }

      ProgressView(value: stage.progress)
        .frame(maxWidth: 420)
        .accessibilityLabel(stage.title)
        .accessibilityValue(stage.progress.formatted(.percent))

      Text("Pantrio will prepare suggestions, not make inventory changes.")
        .font(.footnote)
        .foregroundStyle(.secondary)

      Button("Cancel", role: .cancel, action: onCancel)
        .buttonStyle(.bordered)
    }
    .padding(32)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }
}
