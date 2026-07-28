import SwiftUI

enum AppSection: String, CaseIterable, Identifiable, Hashable {
  case home
  case inventory
  case shopping
  case insights
  case settings

  var id: String { rawValue }

  var title: LocalizedStringKey {
    switch self {
    case .home: "Home"
    case .inventory: "Inventory"
    case .shopping: "Shopping"
    case .insights: "Insights"
    case .settings: "Settings"
    }
  }

  var symbolName: String {
    switch self {
    case .home: "house"
    case .inventory: "cabinet"
    case .shopping: "cart"
    case .insights: "chart.bar.xaxis"
    case .settings: "gearshape"
    }
  }
}

enum PresentedSheet: Identifiable, Hashable {
  case manualEntry
  case quickEntry
  case barcode
  case storageScan
  case receipt
  case shoppingItem
  case paywall

  var id: String {
    switch self {
    case .manualEntry: "manual-entry"
    case .quickEntry: "quick-entry"
    case .barcode: "barcode"
    case .storageScan: "storage-scan"
    case .receipt: "receipt"
    case .shoppingItem: "shopping-item"
    case .paywall: "paywall"
    }
  }
}
