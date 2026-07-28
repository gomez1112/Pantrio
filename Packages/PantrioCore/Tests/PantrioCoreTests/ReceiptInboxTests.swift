import Foundation
import Testing

@testable import PantrioCore

@Suite("Receipt inbox")
struct ReceiptInboxTests {
  @Test("Round-trips an imported receipt and removes both files")
  func roundTrip() async throws {
    let root = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let inbox = ReceiptInbox(directoryURL: root)
    let source = Data("sample receipt".utf8)

    let item = try await inbox.enqueue(
      data: source,
      originalFileName: "My Receipt.pdf",
      utTypeIdentifier: "com.adobe.pdf"
    )

    let pending = try await inbox.pendingItems()
    #expect(pending.count == 1)
    #expect(pending.first?.id == item.id)
    #expect(pending.first?.fileName == item.fileName)
    #expect(pending.first?.utTypeIdentifier == item.utTypeIdentifier)
    #expect(try await inbox.payload(for: item) == source)

    try await inbox.remove(item)
    #expect(try await inbox.pendingItems().isEmpty)
  }
}
