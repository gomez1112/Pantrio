import Foundation
import Observation
import PantrioCore

#if os(iOS)
  import VisionKit
#endif

@MainActor
@Observable
final class BarcodeFlowModel {
  enum Phase: Equatable {
    case preparing
    case scanning
    case permissionDenied
    case unavailable(String)
    case confirming
  }

  var phase: Phase = .preparing
  var manualBarcode = ""
  var draft = ManualEntryDraft()
  var repeatScanning = true
  var matchedKnownProduct = false
  var errorMessage: String?

  private let lookupService: any ProductLookupService

  init(lookupService: any ProductLookupService = LocalProductLookupService()) {
    self.lookupService = lookupService
  }

  func prepareCamera() async {
    #if os(iOS)
      guard DataScannerSupport.isSupported else {
        phase = .unavailable(
          "Live barcode scanning is not available on this device. Enter the barcode manually.")
        return
      }
      phase = await CameraPermission.request() ? .scanning : .permissionDenied
    #else
      phase = .unavailable("Use manual barcode entry on Mac.")
    #endif
  }

  func recognize(_ rawValue: String, knownItems: [FoodItem]) async {
    guard let normalized = BarcodeNormalizer.normalize(rawValue) else {
      errorMessage = "Enter a UPC-A, UPC-E, EAN-8, or EAN-13 barcode."
      return
    }
    let snapshots = knownItems.map(\.snapshot)
    if let match = await lookupService.product(for: normalized.digits, knownProducts: snapshots),
      let item = knownItems.first(where: { $0.id == match.product.id })
    {
      draft = ManualEntryDraft()
      draft.name = item.name
      draft.brand = item.brand ?? ""
      draft.barcode = normalized.digits
      draft.category = item.category
      draft.storageLocation = item.defaultStorageLocation
      draft.unit = item.defaultUnit
      if let days = item.defaultShelfLifeDays {
        draft.hasExpirationDate = true
        draft.expirationDate = Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now
      }
      matchedKnownProduct = true
    } else {
      draft = ManualEntryDraft()
      draft.barcode = normalized.digits
      matchedKnownProduct = false
    }
    phase = .confirming
  }

  func scanAgain() {
    draft = ManualEntryDraft()
    manualBarcode = ""
    matchedKnownProduct = false
    phase = .scanning
  }
}

#if os(iOS)
  @MainActor
  enum DataScannerSupport {
    static var isSupported: Bool {
      DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }
  }
#else
  enum DataScannerSupport {
    static let isSupported = false
  }
#endif
