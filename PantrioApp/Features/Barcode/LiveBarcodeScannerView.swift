#if os(iOS)
  import SwiftUI
  import VisionKit

  struct LiveBarcodeScannerView: UIViewControllerRepresentable {
    var onRecognized: (String) -> Void
    var onUnavailable: (String) -> Void

    func makeCoordinator() -> Coordinator {
      Coordinator(onRecognized: onRecognized, onUnavailable: onUnavailable)
    }

    func makeUIViewController(context: Context) -> DataScannerViewController {
      let controller = DataScannerViewController(
        recognizedDataTypes: [
          .barcode(symbologies: [.ean13, .ean8, .upce])
        ],
        qualityLevel: .balanced,
        recognizesMultipleItems: false,
        isHighFrameRateTrackingEnabled: false,
        isPinchToZoomEnabled: true,
        isGuidanceEnabled: true,
        isHighlightingEnabled: true
      )
      controller.delegate = context.coordinator
      do {
        try controller.startScanning()
      } catch {
        onUnavailable(error.localizedDescription)
      }
      return controller
    }

    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {}

    static func dismantleUIViewController(
      _ controller: DataScannerViewController, coordinator: Coordinator
    ) {
      controller.stopScanning()
    }

    @MainActor
    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
      private let onRecognized: (String) -> Void
      private let onUnavailable: (String) -> Void
      private var deliveredValue: String?

      init(onRecognized: @escaping (String) -> Void, onUnavailable: @escaping (String) -> Void) {
        self.onRecognized = onRecognized
        self.onUnavailable = onUnavailable
      }

      func dataScanner(
        _ dataScanner: DataScannerViewController,
        didAdd addedItems: [RecognizedItem],
        allItems: [RecognizedItem]
      ) {
        for item in addedItems {
          guard case .barcode(let barcode) = item,
            let value = barcode.payloadStringValue,
            value != deliveredValue
          else { continue }
          deliveredValue = value
          dataScanner.stopScanning()
          onRecognized(value)
          return
        }
      }

      func dataScanner(
        _ dataScanner: DataScannerViewController,
        becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
      ) {
        onUnavailable(error.localizedDescription)
      }
    }
  }
#endif
