import Foundation
import PantrioCore
import UniformTypeIdentifiers

nonisolated struct LoadedReceiptFile: Sendable {
  let data: Data
  let fileName: String
  let utTypeIdentifier: String
}

actor ReceiptFileLoader {
  func load(_ url: URL) throws -> LoadedReceiptFile {
    let didAccess = url.startAccessingSecurityScopedResource()
    defer {
      if didAccess { url.stopAccessingSecurityScopedResource() }
    }
    let values = try? url.resourceValues(forKeys: [.contentTypeKey, .nameKey])
    return LoadedReceiptFile(
      data: try Data(contentsOf: url, options: [.mappedIfSafe]),
      fileName: values?.name ?? url.lastPathComponent,
      utTypeIdentifier: values?.contentType?.identifier
        ?? UTType(filenameExtension: url.pathExtension)?.identifier
        ?? UTType.data.identifier
    )
  }
}

enum AppReceiptInbox {
  static func make() -> ReceiptInbox? {
    guard
      let container = FileManager.default.containerURL(
        forSecurityApplicationGroupIdentifier: AppConstants.appGroupIdentifier
      )
    else { return nil }
    return ReceiptInbox(
      directoryURL: container.appendingPathComponent(
        AppConstants.receiptInboxFolderName,
        isDirectory: true
      )
    )
  }
}
