import SwiftUI

struct RootView: View {
  @Environment(AppModel.self) private var appModel
  #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  #endif

  var body: some View {
    Group {
      #if os(macOS)
        SidebarRootView()
      #else
        if horizontalSizeClass == .compact {
          PhoneTabRootView()
        } else {
          SidebarRootView()
        }
      #endif
    }
    .tint(PantrioPalette.accent)
    .sheet(
      item: Binding(
        get: { appModel.presentedSheet },
        set: { appModel.presentedSheet = $0 }
      )
    ) { sheet in
      NavigationStack {
        switch sheet {
        case .manualEntry:
          ManualEntryView(mode: .detailed)
        case .quickEntry:
          ManualEntryView(mode: .quick)
        case .barcode:
          BarcodeFlowView()
        case .storageScan:
          StorageScanView()
        case .receipt:
          ReceiptImportView()
        case .shoppingItem:
          ShoppingItemEditorView()
        case .paywall:
          PaywallView()
        }
      }
    }
    .alert(
      "iCloud Sync Status",
      isPresented: Binding(
        get: { appModel.persistenceMessage != nil },
        set: { if !$0 { appModel.persistenceMessage = nil } }
      )
    ) {
      Button("OK", role: .cancel) { appModel.persistenceMessage = nil }
    } message: {
      Text(appModel.persistenceMessage ?? "")
    }
  }
}
