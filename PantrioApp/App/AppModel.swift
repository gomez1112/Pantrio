import Foundation
import Observation
import PantrioCore

@MainActor
@Observable
final class AppModel {
  var selectedSection: AppSection = .home
  var presentedSheet: PresentedSheet?
  var inventorySearchText = ""
  var selectedInventoryFilter: InventorySmartFilter = .all
  var selectedStorageLocation: StorageLocation?
  var persistenceMode: PantrioStoreMode
  var persistenceMessage: String?
  var shouldShowPrivacyNotice = false
  var startupFailureMessage: String?

  init(
    persistenceMode: PantrioStoreMode,
    persistenceMessage: String?,
    startupFailureMessage: String? = nil
  ) {
    self.persistenceMode = persistenceMode
    self.persistenceMessage = persistenceMessage
    self.startupFailureMessage = startupFailureMessage
  }

  func open(_ section: AppSection) {
    selectedSection = section
  }

  func present(_ sheet: PresentedSheet) {
    presentedSheet = sheet
  }

  func handle(url: URL) {
    guard url.scheme == AppConstants.deepLinkScheme else { return }
    switch url.host {
    case "add": present(.quickEntry)
    case "barcode": present(.barcode)
    case "storage-scan", "space-scan": present(.storageScan)
    case "receipt": present(.receipt)
    case "shopping": open(.shopping)
    case "inventory": open(.inventory)
    case "insights": open(.insights)
    case "settings": open(.settings)
    case "privacy":
      open(.settings)
      shouldShowPrivacyNotice = true
    default: break
    }
  }
}
