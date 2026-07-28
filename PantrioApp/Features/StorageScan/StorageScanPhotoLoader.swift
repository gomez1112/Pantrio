import Foundation
import PantrioCore

actor StorageScanPhotoLoader {
  func loadFiles(
    _ urls: [URL],
    startingAt start: Int
  ) throws -> [StorageScanPhotoInput] {
    try urls.enumerated().map { offset, url in
      try Task.checkCancellation()
      let didAccess = url.startAccessingSecurityScopedResource()
      defer {
        if didAccess { url.stopAccessingSecurityScopedResource() }
      }

      let data = try Data(contentsOf: url, options: [.mappedIfSafe])
      guard !data.isEmpty else { throw StorageScanError.unsupportedFile }
      return StorageScanPhotoInput(
        data: data,
        label: url.deletingPathExtension().lastPathComponent.nilIfBlank
          ?? "Shelf photo \(start + offset + 1)"
      )
    }
  }
}
