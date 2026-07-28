import Foundation
import PantrioCore
import Vision

actor VisionStorageEvidenceExtractor {
  func extract(from photos: [PreparedStorageScanPhoto]) async throws
    -> [StorageScanPhotoEvidence]
  {
    var evidence: [StorageScanPhotoEvidence] = []
    evidence.reserveCapacity(photos.count)

    for photo in photos {
      try Task.checkCancellation()
      async let recognizedText = bestEffortText(in: photo.data)
      async let barcodes = bestEffortBarcodes(in: photo.data)
      let photoEvidence = await (recognizedText, barcodes)
      try Task.checkCancellation()
      evidence.append(
        StorageScanPhotoEvidence(
          photoID: photo.id,
          photoLabel: photo.label,
          recognizedText: photoEvidence.0,
          barcodes: photoEvidence.1
        ))
    }
    return evidence
  }

  private func bestEffortText(in data: Data) async -> [StorageScanTextEvidence] {
    (try? await recognizeText(in: data)) ?? []
  }

  private func bestEffortBarcodes(in data: Data) async -> [String] {
    (try? await recognizeBarcodes(in: data)) ?? []
  }

  private func recognizeText(in data: Data) async throws -> [StorageScanTextEvidence] {
    var request = RecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    let observations = try await request.perform(on: data)

    return observations.compactMap { observation in
      guard let candidate = observation.topCandidates(1).first else { return nil }
      let text = candidate.string.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !text.isEmpty else { return nil }
      return StorageScanTextEvidence(
        text: text,
        confidence: Double(candidate.confidence)
      )
    }
  }

  private func recognizeBarcodes(in data: Data) async throws -> [String] {
    let request = DetectBarcodesRequest()
    let observations = try await request.perform(on: data)
    var seen: Set<String> = []
    return observations.compactMap { observation in
      guard let value = observation.payloadString,
        let normalized = BarcodeNormalizer.normalize(value),
        seen.insert(normalized.digits).inserted
      else { return nil }
      return normalized.digits
    }
  }
}
