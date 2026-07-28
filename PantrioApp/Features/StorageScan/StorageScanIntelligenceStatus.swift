import Foundation

#if canImport(FoundationModels)
  import FoundationModels
#endif

enum StorageScanIntelligenceStatus: Sendable, Equatable {
  case available
  case visionOnly(String)

  var supportsSceneUnderstanding: Bool {
    if case .available = self { return true }
    return false
  }

  var title: String {
    switch self {
    case .available: "On-device visual understanding"
    case .visionOnly: "Limited recognition mode"
    }
  }

  var message: String {
    switch self {
    case .available:
      "Pantrio can suggest visible groceries using Apple’s on-device model, Vision text recognition, and barcode reading."
    case .visionOnly(let reason):
      "\(reason) Pantrio will still read visible labels and barcodes and match products already saved on this device."
    }
  }

  static var current: StorageScanIntelligenceStatus {
    #if canImport(FoundationModels)
      switch SystemLanguageModel.default.availability {
      case .available:
        return .available
      case .unavailable(.deviceNotEligible):
        return .visionOnly("Apple Intelligence is not supported on this device.")
      case .unavailable(.appleIntelligenceNotEnabled):
        return .visionOnly("Apple Intelligence is turned off.")
      case .unavailable(.modelNotReady):
        return .visionOnly("The on-device model is not ready yet.")
      case .unavailable:
        return .visionOnly("On-device visual understanding is currently unavailable.")
      }
    #else
      return .visionOnly("On-device visual understanding is not available in this build.")
    #endif
  }
}
