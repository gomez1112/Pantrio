import SwiftUI

struct PhoneTabRootView: View {
  @Environment(AppModel.self) private var appModel

  var body: some View {
    @Bindable var appModel = appModel
    TabView(selection: $appModel.selectedSection) {
      NavigationStack { HomeView() }
        .tabItem { Label(AppSection.home.title, systemImage: AppSection.home.symbolName) }
        .tag(AppSection.home)

      NavigationStack { InventoryView() }
        .tabItem { Label(AppSection.inventory.title, systemImage: AppSection.inventory.symbolName) }
        .tag(AppSection.inventory)

      NavigationStack { ShoppingView() }
        .tabItem { Label(AppSection.shopping.title, systemImage: AppSection.shopping.symbolName) }
        .tag(AppSection.shopping)

      NavigationStack { InsightsView() }
        .tabItem { Label(AppSection.insights.title, systemImage: AppSection.insights.symbolName) }
        .tag(AppSection.insights)

      NavigationStack { SettingsView() }
        .tabItem { Label(AppSection.settings.title, systemImage: AppSection.settings.symbolName) }
        .tag(AppSection.settings)
    }
  }
}
