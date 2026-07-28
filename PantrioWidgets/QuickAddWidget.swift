import PantrioCore
import SwiftUI
import WidgetKit

struct QuickAddWidgetView: View {
  @Environment(\.widgetFamily) private var family

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      WidgetHeader(title: "Quick Add", symbol: "plus.circle")
      if isAccessoryCircular {
        Link(destination: URL(string: "\(PantrioIdentifiers.deepLinkScheme)://add")!) {
          Image(systemName: "plus")
            .font(.title2)
        }
        .accessibilityLabel("Quick add an inventory item")
      } else {
        HStack(spacing: 10) {
          quickLink("Item", symbol: "plus", host: "add")
          quickLink("Barcode", symbol: "barcode.viewfinder", host: "barcode")
          if family == .systemMedium {
            quickLink("Space", symbol: "camera.viewfinder", host: "storage-scan")
            quickLink("Receipt", symbol: "doc.viewfinder", host: "receipt")
          }
        }
        Spacer(minLength: 0)
      }
    }
    .containerBackground(.fill.tertiary, for: .widget)
  }

  private var isAccessoryCircular: Bool {
#if os(macOS)
    false
#else
    family == .accessoryCircular
#endif
  }

  private func quickLink(_ title: String, symbol: String, host: String) -> some View {
    Link(destination: URL(string: "\(PantrioIdentifiers.deepLinkScheme)://\(host)")!) {
      VStack(spacing: 4) {
        Image(systemName: symbol)
          .font(.title3)
        Text(title)
          .font(.caption2)
          .lineLimit(1)
      }
      .frame(maxWidth: .infinity)
    }
    .accessibilityLabel(title)
  }
}

struct QuickAddWidget: Widget {
  let kind = "Pantrio.QuickAdd"

  private static var supportedFamilies: [WidgetFamily] {
#if os(macOS)
    [.systemSmall, .systemMedium]
#else
    [.systemSmall, .systemMedium, .accessoryCircular]
#endif
  }

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: PantrioWidgetProvider()) { _ in
      QuickAddWidgetView()
    }
    .configurationDisplayName("Quick Add")
    .description("Open manual entry, barcode scanning, space scanning, or receipt import.")
    .supportedFamilies(Self.supportedFamilies)
  }
}
