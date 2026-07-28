#if os(iOS)
  import SwiftUI
  import VisionKit

  struct ReceiptDocumentScannerView: UIViewControllerRepresentable {
    let onScanned: ([Data]) -> Void
    let onCancel: () -> Void
    let onFailure: (Error) -> Void

    func makeCoordinator() -> Coordinator {
      Coordinator(onScanned: onScanned, onCancel: onCancel, onFailure: onFailure)
    }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
      let controller = VNDocumentCameraViewController()
      controller.delegate = context.coordinator
      return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
      private let onScanned: ([Data]) -> Void
      private let onCancel: () -> Void
      private let onFailure: (Error) -> Void

      init(
        onScanned: @escaping ([Data]) -> Void,
        onCancel: @escaping () -> Void,
        onFailure: @escaping (Error) -> Void
      ) {
        self.onScanned = onScanned
        self.onCancel = onCancel
        self.onFailure = onFailure
      }

      func documentCameraViewController(
        _ controller: VNDocumentCameraViewController,
        didFinishWith scan: VNDocumentCameraScan
      ) {
        let pages = (0..<scan.pageCount).compactMap { index in
          scan.imageOfPage(at: index).jpegData(compressionQuality: 0.94)
        }
        controller.dismiss(animated: true) { [onScanned] in onScanned(pages) }
      }

      func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        controller.dismiss(animated: true, completion: onCancel)
      }

      func documentCameraViewController(
        _ controller: VNDocumentCameraViewController,
        didFailWithError error: Error
      ) {
        controller.dismiss(animated: true) { [onFailure] in onFailure(error) }
      }
    }
  }
#endif
