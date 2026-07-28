import SwiftUI

struct PhoneTabRootView: View {
  @Environment(AppModel.self) private var appModel

  var body: some View {
    @Bindable var appModel = appModel
    TabView(selection: $appModel.selectedSection) {
      Tab(
        AppSection.home.title,
        systemImage: AppSection.home.symbolName,
        value: AppSection.home
      ) {
        NavigationStack { HomeView() }
      }

      Tab(
        AppSection.inventory.title,
        systemImage: AppSection.inventory.symbolName,
        value: AppSection.inventory
      ) {
        NavigationStack { InventoryView() }
      }

      Tab(
        AppSection.shopping.title,
        systemImage: AppSection.shopping.symbolName,
        value: AppSection.shopping
      ) {
        NavigationStack { ShoppingView() }
      }

      Tab(
        AppSection.insights.title,
        systemImage: AppSection.insights.symbolName,
        value: AppSection.insights
      ) {
        NavigationStack { InsightsView() }
      }

      Tab(
        AppSection.settings.title,
        systemImage: AppSection.settings.symbolName,
        value: AppSection.settings
      ) {
        NavigationStack { SettingsView() }
      }
    }
  }
}
