import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import PantrioCore

struct PreparedStorageScanPhoto: Identifiable, Sendable {
  let id: UUID
  let data: Data
  let label: String
  let capturedAt: Date
}

actor StorageScanImagePreparer {
  private let context = CIContext(options: [.cacheIntermediates: false])
  private let maximumDimension = 1_600

  func prepare(_ photos: [StorageScanPhotoInput]) throws -> [PreparedStorageScanPhoto] {
    guard !photos.isEmpty else { throw StorageScanError.noPhotos }
    var output: [PreparedStorageScanPhoto] = []
    output.reserveCapacity(photos.count)

    for photo in photos.prefix(8) {
      try Task.checkCancellation()
      output.append(
        PreparedStorageScanPhoto(
          id: photo.id,
          data: try prepareImage(photo.data),
          label: photo.label,
          capturedAt: photo.capturedAt
        ))
    }
    return output
  }

  private func prepareImage(_ data: Data) throws -> Data {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
      throw StorageScanError.unreadableImage
    }

    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceThumbnailMaxPixelSize: maximumDimension,
      kCGImageSourceShouldCacheImmediately: true,
    ]
    guard let thumbnail = CGImageSourceCreateThumbnailAtIndex(
      source,
      0,
      options as CFDictionary
    ) else {
      throw StorageScanError.unreadableImage
    }

    let image = CIImage(cgImage: thumbnail)
    guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
      let output = context.jpegRepresentation(
        of: image,
        colorSpace: colorSpace,
        options: [kCGImageDestinationLossyCompressionQuality as CIImageRepresentationOption: 0.86]
      )
    else { throw StorageScanError.renderingFailed }
    return output
  }
}
