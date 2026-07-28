import Foundation
import PantrioCore
import Vision

actor VisionReceiptOCR {
  func recognize(pageData: [Data]) async throws -> [OCRTextLine] {
    var output: [OCRTextLine] = []
    var sequence = 0

    for data in pageData {
      try Task.checkCancellation()
      var request = RecognizeTextRequest()
      request.recognitionLevel = .accurate
      request.usesLanguageCorrection = true
      let observations = try await request.perform(on: data)

      for observation in observations {
        guard let candidate = observation.topCandidates(1).first else { continue }
        let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { continue }
        output.append(
          OCRTextLine(
            text: text,
            confidence: Double(candidate.confidence),
            sequence: sequence
          ))
        sequence += 1
      }
    }
    return output
  }
}

actor ReceiptParsingService {
  func parse(
    lines: [OCRTextLine],
    currencyCode: String,
    now: Date = .now
  ) throws -> ReceiptDraft {
    try ReceiptParser(defaultCurrencyCode: currencyCode).parse(lines: lines, now: now)
  }

  func parse(
    text: String,
    currencyCode: String,
    now: Date = .now
  ) throws -> ReceiptDraft {
    try ReceiptParser(defaultCurrencyCode: currencyCode).parse(text: text, now: now)
  }
}
