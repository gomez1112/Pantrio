import AppIntents
import Foundation

struct StartBarcodeScanIntent: AppIntent {
  static let title: LocalizedStringResource = "Scan a Barcode"
  static let description = IntentDescription("Opens Pantrio's barcode scanner.")

  func perform() async throws -> some IntentResult & OpensIntent {
    let url = URL(string: "\(AppConstants.deepLinkScheme)://barcode")!
    return .result(opensIntent: OpenURLIntent(url))
  }
}

struct StartReceiptScanIntent: AppIntent {
  static let title: LocalizedStringResource = "Scan a Receipt"
  static let description = IntentDescription("Opens Pantrio's review-first receipt importer.")

  func perform() async throws -> some IntentResult & OpensIntent {
    let url = URL(string: "\(AppConstants.deepLinkScheme)://receipt")!
    return .result(opensIntent: OpenURLIntent(url))
  }
}

struct StartStorageScanIntent: AppIntent {
  static let title: LocalizedStringResource = "Scan a Refrigerator or Pantry"
  static let description = IntentDescription(
    "Opens Pantrio's review-first visual inventory scanner."
  )

  func perform() async throws -> some IntentResult & OpensIntent {
    let url = URL(string: "\(AppConstants.deepLinkScheme)://storage-scan")!
    return .result(opensIntent: OpenURLIntent(url))
  }
}
