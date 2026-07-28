import SwiftUI

struct EmptyFeatureView: View {
  let title: LocalizedStringKey
  let message: LocalizedStringKey
  let systemImage: String
  var actionTitle: LocalizedStringKey?
  var action: (() -> Void)?

  var body: some View {
    ContentUnavailableView {
      Label(title, systemImage: systemImage)
    } description: {
      Text(message)
    } actions: {
      if let actionTitle, let action {
        Button(actionTitle, action: action)
          .buttonStyle(.borderedProminent)
      }
    }
  }
}
