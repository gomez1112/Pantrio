#if os(iOS)
  import AVFoundation

  struct CameraPermission {
    static func request() async -> Bool {
      switch AVCaptureDevice.authorizationStatus(for: .video) {
      case .authorized:
        true
      case .notDetermined:
        await AVCaptureDevice.requestAccess(for: .video)
      case .denied, .restricted:
        false
      @unknown default:
        false
      }
    }
  }
#endif
