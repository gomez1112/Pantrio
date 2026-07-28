import Foundation
import PantrioCore
import SwiftUI

#if os(iOS)
  import UIKit
#elseif os(macOS)
  import AppKit
#endif

struct StorageScanPhotoThumbnail: View {
  let photo: StorageScanPhotoInput
  let onRemove: (() -> Void)?

  init(
    photo: StorageScanPhotoInput,
    onRemove: (() -> Void)? = nil
  ) {
    self.photo = photo
    self.onRemove = onRemove
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      ZStack(alignment: .topTrailing) {
        thumbnail
          .frame(maxWidth: .infinity)
          .frame(height: 104)
          .background(.quaternary, in: .rect(cornerRadius: 12))
          .clipShape(.rect(cornerRadius: 12))

        if let onRemove {
          Button("Remove \(photo.label)", systemImage: "xmark.circle.fill", action: onRemove)
            .labelStyle(.iconOnly)
            .font(.title3)
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, .black.opacity(0.62))
            .padding(6)
            .buttonStyle(.plain)
        }
      }

      Text(photo.label)
        .font(.caption)
        .lineLimit(1)
        .foregroundStyle(.secondary)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("\(photo.label), storage scan photo")
    .accessibilityHint(onRemove == nil ? "Used as visual reference during review." : "Use the remove button to exclude this photo.")
  }

  @ViewBuilder
  private var thumbnail: some View {
    if let image {
      image
        .resizable()
        .scaledToFill()
        .accessibilityHidden(true)
    } else {
      Image(systemName: "photo.badge.exclamationmark")
        .font(.title)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }
  }

  private var image: Image? {
    #if os(iOS)
      guard let uiImage = UIImage(data: photo.data) else { return nil }
      return Image(uiImage: uiImage)
    #elseif os(macOS)
      guard let nsImage = NSImage(data: photo.data) else { return nil }
      return Image(nsImage: nsImage)
    #else
      return nil
    #endif
  }
}
