import SwiftUI

struct AboutView: View {
  @Environment(\.openURL) private var openURL

  var body: some View {
    List {
      Section {
        VStack(spacing: 12) {
          Image(systemName: "cabinet.fill")
            .font(.system(size: 54))
            .foregroundStyle(.tint)
          Text("Pantrio")
            .font(.largeTitle.bold())
          Text(
            "Know what you have, what needs attention, and what groceries cost—without turning food into a judgment or a meal plan."
          )
          .multilineTextAlignment(.center)
          .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical)
        .accessibilityElement(children: .combine)
      }

      Section("Build") {
        LabeledContent("Version", value: version)
        LabeledContent("Platforms", value: "iPhone, iPad, Mac")
        LabeledContent("Data model", value: "SwiftData + private CloudKit")
      }

      Section("Support") {
        Button("Email Support") {
          if let url = URL(string: "mailto:support@example.com?subject=Pantrio%20Support") {
            openURL(url)
          }
        }
        NavigationLink("Read the Privacy Summary") {
          PrivacyView()
        }
      }

      Section {
        Text(
          "Saved dates are organizational estimates and are not food-safety guarantees. Use your judgment and follow authoritative storage and safety guidance."
        )
        .font(.footnote)
        .foregroundStyle(.secondary)
      }
    }
    .navigationTitle("About")
  }

  private var version: String {
    let short =
      Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
    return "\(short) (\(build))"
  }
}
