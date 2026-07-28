import Foundation
import UniformTypeIdentifiers

nonisolated enum ReceiptSource: Sendable {
  case scannedPages([Data])
  case image(Data, fileName: String)
  case document(Data, fileName: String, utTypeIdentifier: String)
  case recognizedText(String)

  var displayName: String {
    switch self {
    case .scannedPages: "Scanned receipt"
    case .image(_, let fileName): fileName
    case .document(_, let fileName, _): fileName
    case .recognizedText: "Sample receipt"
    }
  }
}

nonisolated struct PreparedReceiptArtifact: Sendable {
  var pageImageData: [Data]
  var directRecognizedText: String?
  var originalData: Data?
  var originalFileName: String?
  var originalUTTypeIdentifier: String?

  static func text(_ value: String) -> Self {
    Self(
      pageImageData: [],
      directRecognizedText: value,
      originalData: nil,
      originalFileName: nil,
      originalUTTypeIdentifier: nil
    )
  }
}

enum ReceiptSourceError: LocalizedError {
  case unsupportedFile
  case unreadableImage
  case emptyDocument
  case renderingFailed

  var errorDescription: String? {
    switch self {
    case .unsupportedFile: "Choose an image or PDF receipt."
    case .unreadableImage: "The selected image could not be read."
    case .emptyDocument: "The PDF does not contain any pages."
    case .renderingFailed: "The receipt could not be prepared for recognition."
    }
  }
}
