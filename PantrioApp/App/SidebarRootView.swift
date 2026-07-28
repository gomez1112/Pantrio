import SwiftUI

struct SidebarRootView: View {
  @Environment(AppModel.self) private var appModel

  var body: some View {
    @Bindable var appModel = appModel
    NavigationSplitView {
      Group {
        #if os(macOS)
          List(AppSection.allCases, selection: $appModel.selectedSection) { section in
            Label(section.title, systemImage: section.symbolName)
              .tag(section)
          }
        #else
          List {
            ForEach(AppSection.allCases) { section in
              Button {
                appModel.open(section)
              } label: {
                Label(section.title, systemImage: section.symbolName)
              }
              .buttonStyle(.plain)
            }
          }
        #endif
      }
      .navigationTitle("Pantrio")
      .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 280)
    } detail: {
      NavigationStack {
        switch appModel.selectedSection {
        case .home: HomeView()
        case .inventory: InventoryView()
        case .shopping: ShoppingView()
        case .insights: InsightsView()
        case .settings: SettingsView()
        }
      }
    }
  }
}
