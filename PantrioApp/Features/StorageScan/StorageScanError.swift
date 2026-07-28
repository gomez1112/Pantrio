import Foundation

enum StorageScanError: LocalizedError, Sendable {
  case noPhotos
  case unreadableImage
  case renderingFailed
  case cameraUnavailable
  case unsupportedFile
  case noHousehold
  case noSelectedItems
  case invalidCandidate(String)

  var errorDescription: String? {
    switch self {
    case .noPhotos:
      "Add at least one refrigerator, freezer, pantry, or shelf photo."
    case .unreadableImage:
      "One of the selected photos could not be read. Try another image."
    case .renderingFailed:
      "Pantrio could not prepare one of the photos for local analysis."
    case .cameraUnavailable:
      "The camera is not available. Import a photo or image file instead."
    case .unsupportedFile:
      "Choose a supported image file."
    case .noHousehold:
      "Pantrio could not find the current household. Close this flow and try again."
    case .noSelectedItems:
      "Select at least one reviewed item to add."
    case .invalidCandidate(let name):
      "Review the name and quantity for \(name.isEmpty ? "the selected item" : name)."
    }
  }
}

enum StorageScanProcessingStage: String, CaseIterable, Sendable, Hashable {
  case preparingImages
  case readingLabels
  case understandingScene
  case matchingProducts
  case readyForReview

  var title: String {
    switch self {
    case .preparingImages: "Preparing photos"
    case .readingLabels: "Reading visible labels and barcodes"
    case .understandingScene: "Finding visible grocery items"
    case .matchingProducts: "Matching known products"
    case .readyForReview: "Preparing your review"
    }
  }

  var progress: Double {
    guard let index = Self.allCases.firstIndex(of: self) else { return 0 }
    return Double(index + 1) / Double(Self.allCases.count)
  }
}
