import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

actor ReceiptImagePreparer {
  private let context = CIContext(options: [.cacheIntermediates: false])
  private let maximumDimension: CGFloat = 2_800

  func prepare(_ source: ReceiptSource) async throws -> PreparedReceiptArtifact {
    switch source {
    case .recognizedText(let text):
      return .text(text)

    case .scannedPages(let pages):
      guard !pages.isEmpty else { throw ReceiptSourceError.emptyDocument }
      let prepared = try await prepareImages(pages)
      let retained = try makePDF(from: prepared)
      return PreparedReceiptArtifact(
        pageImageData: prepared,
        directRecognizedText: nil,
        originalData: retained,
        originalFileName: "Scanned Receipt.pdf",
        originalUTTypeIdentifier: UTType.pdf.identifier
      )

    case .image(let data, let fileName):
      let prepared = try await prepareImage(data)
      return PreparedReceiptArtifact(
        pageImageData: [prepared],
        directRecognizedText: nil,
        originalData: data,
        originalFileName: fileName,
        originalUTTypeIdentifier: UTType.image.identifier
      )

    case .document(let data, let fileName, let utTypeIdentifier):
      let type = UTType(utTypeIdentifier)
      if type?.conforms(to: .pdf) == true || fileName.lowercased().hasSuffix(".pdf") {
        let rendered = try renderPDF(data)
        let prepared = try await prepareImages(rendered)
        return PreparedReceiptArtifact(
          pageImageData: prepared,
          directRecognizedText: nil,
          originalData: data,
          originalFileName: fileName,
          originalUTTypeIdentifier: UTType.pdf.identifier
        )
      }
      guard type?.conforms(to: .image) == true || imageSourceCanRead(data) else {
        throw ReceiptSourceError.unsupportedFile
      }
      let prepared = try await prepareImage(data)
      return PreparedReceiptArtifact(
        pageImageData: [prepared],
        directRecognizedText: nil,
        originalData: data,
        originalFileName: fileName,
        originalUTTypeIdentifier: utTypeIdentifier
      )
    }
  }

  private func prepareImages(_ images: [Data]) async throws -> [Data] {
    var result: [Data] = []
    result.reserveCapacity(images.count)
    for data in images {
      try Task.checkCancellation()
      result.append(try await prepareImage(data))
    }
    return result
  }

  private func prepareImage(_ data: Data) async throws -> Data {
    guard var image = CIImage(data: data, options: [.applyOrientationProperty: true]) else {
      throw ReceiptSourceError.unreadableImage
    }

    let request = DetectDocumentSegmentationRequest()
    if let observation = try? await request.perform(on: image), observation.confidence >= 0.45 {
      let filter = CIFilter.perspectiveCorrection()
      filter.inputImage = image
      filter.topLeft = imagePoint(observation.topLeft, in: image.extent)
      filter.topRight = imagePoint(observation.topRight, in: image.extent)
      filter.bottomRight = imagePoint(observation.bottomRight, in: image.extent)
      filter.bottomLeft = imagePoint(observation.bottomLeft, in: image.extent)
      if let corrected = filter.outputImage, !corrected.extent.isEmpty {
        image = corrected
      }
    }

    let extent = image.extent.integral
    let largestSide = max(extent.width, extent.height)
    if largestSide > maximumDimension {
      let scale = maximumDimension / largestSide
      image = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    }

    let outputExtent = image.extent.integral
    guard !outputExtent.isEmpty,
      let renderedImage = context.createCGImage(image.cropped(to: outputExtent), from: outputExtent),
      let data = encodeJPEG(renderedImage)
    else { throw ReceiptSourceError.renderingFailed }
    return data
  }

  private func imagePoint(_ point: NormalizedPoint, in extent: CGRect) -> CGPoint {
    CGPoint(
      x: extent.minX + CGFloat(point.x) * extent.width,
      y: extent.minY + CGFloat(point.y) * extent.height
    )
  }

  private func imageSourceCanRead(_ data: Data) -> Bool {
    CGImageSourceCreateWithData(data as CFData, nil) != nil
  }

  private func renderPDF(_ data: Data) throws -> [Data] {
    guard let provider = CGDataProvider(data: data as CFData),
      let document = CGPDFDocument(provider),
      document.numberOfPages > 0
    else { throw ReceiptSourceError.emptyDocument }

    var pages: [Data] = []
    pages.reserveCapacity(document.numberOfPages)
    for index in 1...document.numberOfPages {
      try Task.checkCancellation()
      guard let page = document.page(at: index) else { continue }
      let mediaBox = page.getBoxRect(.mediaBox)
      let scale = min(maximumDimension / max(mediaBox.width, mediaBox.height), 3)
      let width = max(1, Int((mediaBox.width * scale).rounded(.up)))
      let height = max(1, Int((mediaBox.height * scale).rounded(.up)))
      guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
        let bitmap = CGContext(
          data: nil,
          width: width,
          height: height,
          bitsPerComponent: 8,
          bytesPerRow: 0,
          space: colorSpace,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
      else { throw ReceiptSourceError.renderingFailed }

      bitmap.setFillColor(CGColor(gray: 1, alpha: 1))
      bitmap.fill(CGRect(x: 0, y: 0, width: width, height: height))
      let target = CGRect(x: 0, y: 0, width: width, height: height)
      bitmap.concatenate(
        page.getDrawingTransform(.mediaBox, rect: target, rotate: 0, preserveAspectRatio: true))
      bitmap.drawPDFPage(page)
      guard let image = bitmap.makeImage(), let encoded = encodeJPEG(image) else {
        throw ReceiptSourceError.renderingFailed
      }
      pages.append(encoded)
    }
    guard !pages.isEmpty else { throw ReceiptSourceError.emptyDocument }
    return pages
  }

  private func encodeJPEG(_ image: CGImage) -> Data? {
    let output = NSMutableData()
    guard
      let destination = CGImageDestinationCreateWithData(
        output,
        UTType.jpeg.identifier as CFString,
        1,
        nil
      )
    else { return nil }
    CGImageDestinationAddImage(
      destination, image,
      [
        kCGImageDestinationLossyCompressionQuality: 0.92
      ] as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { return nil }
    return output as Data
  }

  private func makePDF(from pageData: [Data]) throws -> Data {
    let output = NSMutableData()
    guard let consumer = CGDataConsumer(data: output as CFMutableData) else {
      throw ReceiptSourceError.renderingFailed
    }
    var pageBox = CGRect(x: 0, y: 0, width: 612, height: 792)
    guard let pdf = CGContext(consumer: consumer, mediaBox: &pageBox, nil) else {
      throw ReceiptSourceError.renderingFailed
    }

    for data in pageData {
      guard let source = CGImageSourceCreateWithData(data as CFData, nil),
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
      else { continue }

      let imageSize = CGSize(width: image.width, height: image.height)
      let scale = min(pageBox.width / imageSize.width, pageBox.height / imageSize.height)
      let fittedSize = CGSize(width: imageSize.width * scale, height: imageSize.height * scale)
      let destination = CGRect(
        x: (pageBox.width - fittedSize.width) / 2,
        y: (pageBox.height - fittedSize.height) / 2,
        width: fittedSize.width,
        height: fittedSize.height
      )
      pdf.beginPDFPage(nil)
      pdf.setFillColor(CGColor(gray: 1, alpha: 1))
      pdf.fill(pageBox)
      pdf.interpolationQuality = .high
      pdf.draw(image, in: destination)
      pdf.endPDFPage()
    }
    pdf.closePDF()
    guard output.length > 0 else { throw ReceiptSourceError.renderingFailed }
    return output as Data
  }
}
