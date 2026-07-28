import Foundation
import Observation
import PantrioCore

@MainActor
@Observable
final class ReceiptProcessingModel {
  enum State: Equatable {
    case choosingSource
    case processing
    case reviewing
    case failed
  }

  var state: State = .choosingSource
  var stage: ReceiptProcessingStage = .preparingImage
  var reviewState: ReceiptReviewState?
  var errorMessage: String?

  private let imagePreparer = ReceiptImagePreparer()
  private let ocr = VisionReceiptOCR()
  private let parser = ReceiptParsingService()
  private var processingTask: Task<Void, Never>?

  isolated deinit {
    processingTask?.cancel()
  }

  var progress: Double {
    guard let index = ReceiptProcessingStage.allCases.firstIndex(of: stage) else { return 0 }
    return Double(index + 1) / Double(ReceiptProcessingStage.allCases.count)
  }

  func process(_ source: ReceiptSource, currencyCode: String) {
    processingTask?.cancel()
    state = .processing
    stage = .preparingImage
    errorMessage = nil

    processingTask = Task { [weak self] in
      guard let self else { return }
      do {
        let artifact = try await imagePreparer.prepare(source)
        try Task.checkCancellation()

        let draft: ReceiptDraft
        if let text = artifact.directRecognizedText {
          stage = .recognizingText
          await Task.yield()
          stage = .extractingMetadata
          draft = try await parser.parse(text: text, currencyCode: currencyCode)
        } else {
          stage = .recognizingText
          let lines = try await ocr.recognize(pageData: artifact.pageImageData)
          try Task.checkCancellation()
          stage = .extractingMetadata
          await Task.yield()
          stage = .parsingLineItems
          draft = try await parser.parse(lines: lines, currencyCode: currencyCode)
        }

        stage = .normalizingProducts
        await Task.yield()
        stage = .scoringConfidence
        await Task.yield()
        stage = .readyForReview
        reviewState = ReceiptReviewState(draft: draft, artifact: artifact)
        state = .reviewing
      } catch is CancellationError {
        state = .choosingSource
      } catch {
        errorMessage = error.localizedDescription
        state = .failed
      }
    }
  }

  func cancelProcessing() {
    processingTask?.cancel()
    processingTask = nil
    state = .choosingSource
  }

  func startOver() {
    processingTask?.cancel()
    processingTask = nil
    reviewState = nil
    errorMessage = nil
    state = .choosingSource
  }
}
