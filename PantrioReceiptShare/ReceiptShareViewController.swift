import PantrioCore
import UIKit
import UniformTypeIdentifiers

@MainActor
final class ReceiptShareViewController: UIViewController {
  private let titleLabel = UILabel()
  private let detailLabel = UILabel()
  private let progressView = UIActivityIndicatorView(style: .medium)
  private let closeButton = UIButton(type: .system)
  private var importTask: Task<Void, Never>?

  override func viewDidLoad() {
    super.viewDidLoad()
    configureInterface()
    importTask = Task { [weak self] in
      await self?.importReceipt()
    }
  }

  isolated deinit {
    importTask?.cancel()
  }

  private func configureInterface() {
    view.backgroundColor = .systemBackground
    preferredContentSize = CGSize(width: 420, height: 220)

    titleLabel.text = "Add Receipt to Pantrio"
    titleLabel.font = .preferredFont(forTextStyle: .headline)
    titleLabel.adjustsFontForContentSizeCategory = true
    titleLabel.textAlignment = .center

    detailLabel.text = "Preparing the receipt for local review…"
    detailLabel.font = .preferredFont(forTextStyle: .body)
    detailLabel.adjustsFontForContentSizeCategory = true
    detailLabel.textColor = .secondaryLabel
    detailLabel.textAlignment = .center
    detailLabel.numberOfLines = 0

    progressView.startAnimating()

    closeButton.setTitle("Close", for: .normal)
    closeButton.addTarget(self, action: #selector(close), for: .touchUpInside)
    closeButton.isHidden = true

    let stack = UIStackView(arrangedSubviews: [titleLabel, detailLabel, progressView, closeButton])
    stack.axis = .vertical
    stack.alignment = .center
    stack.spacing = 16
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)

    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(greaterThanOrEqualTo: view.layoutMarginsGuide.leadingAnchor),
      stack.trailingAnchor.constraint(lessThanOrEqualTo: view.layoutMarginsGuide.trailingAnchor),
      stack.centerXAnchor.constraint(equalTo: view.centerXAnchor),
      stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
      detailLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 340),
    ])

    view.accessibilityViewIsModal = true
  }

  private func importReceipt() async {
    do {
      let attachment = try receiptAttachment()
      let data = try await loadData(from: attachment.provider, type: attachment.type)
      try Task.checkCancellation()
      guard
        let container = FileManager.default.containerURL(
          forSecurityApplicationGroupIdentifier: PantrioIdentifiers.appGroup
        )
      else {
        throw ShareReceiptError.appGroupUnavailable
      }

      let inbox = ReceiptInbox(
        directoryURL: container.appendingPathComponent(
          PantrioIdentifiers.receiptInboxFolder,
          isDirectory: true
        )
      )
      let suggestedName = attachment.provider.suggestedName?.trimmingCharacters(
        in: .whitespacesAndNewlines)
      let baseName = suggestedName?.isEmpty == false ? suggestedName! : "Shared Receipt"
      let fileName =
        URL(fileURLWithPath: baseName).pathExtension.isEmpty
        ? "\(baseName).\(attachment.type.preferredFilenameExtension ?? "data")"
        : baseName
      _ = try await inbox.enqueue(
        data: data,
        originalFileName: fileName,
        utTypeIdentifier: attachment.type.identifier
      )

      detailLabel.text =
        "Receipt added. Open Pantrio to review the detected store, prices, and items before saving."
      progressView.stopAnimating()
      closeButton.isHidden = false
      UIAccessibility.post(notification: .announcement, argument: detailLabel.text)
    } catch is CancellationError {
      extensionContext?.cancelRequest(withError: CancellationError())
    } catch {
      detailLabel.text = error.localizedDescription
      progressView.stopAnimating()
      closeButton.isHidden = false
      UIAccessibility.post(notification: .announcement, argument: detailLabel.text)
    }
  }

  private func loadData(from provider: NSItemProvider, type: UTType) async throws -> Data {
    try await withCheckedThrowingContinuation { continuation in
      provider.loadDataRepresentation(forTypeIdentifier: type.identifier) { data, error in
        if let error {
          continuation.resume(throwing: error)
        } else if let data {
          continuation.resume(returning: data)
        } else {
          continuation.resume(throwing: ShareReceiptError.attachmentDataUnavailable)
        }
      }
    }
  }

  private func receiptAttachment() throws -> (provider: NSItemProvider, type: UTType) {
    let providers =
      extensionContext?.inputItems
      .compactMap { $0 as? NSExtensionItem }
      .flatMap { $0.attachments ?? [] } ?? []

    for provider in providers {
      if provider.hasItemConformingToTypeIdentifier(UTType.pdf.identifier) {
        return (provider, .pdf)
      }
      for identifier in provider.registeredTypeIdentifiers {
        guard let type = UTType(identifier), type.conforms(to: .image) else { continue }
        return (provider, type)
      }
    }
    throw ShareReceiptError.unsupportedAttachment
  }

  @objc private func close() {
    extensionContext?.completeRequest(returningItems: [], completionHandler: nil)
  }
}

enum ShareReceiptError: LocalizedError {
  case unsupportedAttachment
  case attachmentDataUnavailable
  case appGroupUnavailable

  var errorDescription: String? {
    switch self {
    case .unsupportedAttachment:
      "Share one receipt image or PDF with Pantrio."
    case .attachmentDataUnavailable:
      "Pantrio could not read data from the shared receipt."
    case .appGroupUnavailable:
      "Pantrio's shared receipt inbox is unavailable. Check the App Group capability."
    }
  }
}
