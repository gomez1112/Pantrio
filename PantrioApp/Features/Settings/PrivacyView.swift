import SwiftUI

struct PrivacyView: View {
  var body: some View {
    List {
      privacySection(
        title: "What Pantrio stores",
        symbol: "externaldrive",
        text:
          "Products, inventory batches, shopping items, purchases, confirmed receipt text, saved-date preferences, and settings are stored in SwiftData. Original receipt images or PDFs are stored only when you choose to retain them. Photos used by Scan a Space are not stored after you save or leave the workflow."
      )
      privacySection(
        title: "What syncs",
        symbol: "icloud",
        text:
          "When the CloudKit-backed store is available, SwiftData records sync through your private iCloud database. A local fallback store is used when CloudKit cannot initialize, and Settings reports that state."
      )
      privacySection(
        title: "What stays local",
        symbol: "iphone.and.arrow.forward",
        text:
          "Barcode matching, receipt recognition, and storage-photo analysis use Apple frameworks on the device. When supported, Scan a Space uses Apple's on-device Foundation Models framework together with Vision. Pantrio does not upload grocery data, receipts, or storage photos to a developer-operated server or external product service."
      )
      privacySection(
        title: "Storage photo scanning",
        symbol: "camera.viewfinder",
        text:
          "Scan a Space creates suggestions from visible items, label text, barcodes, and local product matches. Every selected item must be reviewed before it changes inventory. Photos and temporary recognition evidence are cleared after a successful save and are not included in backup or sync."
      )
      privacySection(
        title: "Receipt retention",
        symbol: "doc.text",
        text:
          "Review can retain the original document or discard it after saving structured fields. Recognized text remains with the purchase so search and audit remain useful."
      )
      privacySection(
        title: "Delete or export",
        symbol: "trash.slash",
        text:
          "You can remove records from their feature screens. Pantrio Pro can export inventory and purchases as CSV and create a structured JSON backup. The backup intentionally excludes binary product photos, original receipt files, and temporary storage-scan photos."
      )
      privacySection(
        title: "Tracking",
        symbol: "hand.raised",
        text:
          "This project includes no advertising SDK, analytics SDK, account system, cross-app tracking, or third-party package."
      )
    }
    .navigationTitle("Privacy")
  }

  private func privacySection(title: String, symbol: String, text: String) -> some View {
    Section {
      Text(text)
        .foregroundStyle(.secondary)
    } header: {
      Label(title, systemImage: symbol)
    }
  }
}
