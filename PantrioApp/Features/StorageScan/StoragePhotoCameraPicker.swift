#if os(iOS)
  import SwiftUI
  import UIKit

  struct StoragePhotoCameraPicker: UIViewControllerRepresentable {
    let onCapture: @MainActor (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
      Coordinator(onCapture: onCapture, dismiss: { dismiss() })
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
      let picker = UIImagePickerController()
      picker.sourceType = .camera
      picker.cameraCaptureMode = .photo
      picker.allowsEditing = false
      picker.delegate = context.coordinator
      return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
      private let onCapture: @MainActor (Data) -> Void
      private let dismiss: @MainActor () -> Void

      init(
        onCapture: @escaping @MainActor (Data) -> Void,
        dismiss: @escaping @MainActor () -> Void
      ) {
        self.onCapture = onCapture
        self.dismiss = dismiss
      }

      func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
      ) {
        defer { dismiss() }
        guard let image = info[.originalImage] as? UIImage,
          let data = image.jpegData(compressionQuality: 0.9)
        else { return }
        onCapture(data)
      }

      func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        dismiss()
      }
    }
  }
#endif
