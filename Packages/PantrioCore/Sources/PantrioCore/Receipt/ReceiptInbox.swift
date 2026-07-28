import Foundation

public struct ReceiptInboxItem: Identifiable, Codable, Hashable, Sendable {
  public let id: UUID
  public let fileName: String
  public let utTypeIdentifier: String
  public let createdAt: Date
  public let payloadFileName: String

  public init(
    id: UUID = UUID(),
    fileName: String,
    utTypeIdentifier: String,
    createdAt: Date = .now,
    payloadFileName: String
  ) {
    self.id = id
    self.fileName = fileName
    self.utTypeIdentifier = utTypeIdentifier
    self.createdAt = createdAt
    self.payloadFileName = payloadFileName
  }
}

public enum ReceiptInboxError: Error, Sendable {
  case invalidFileName
  case missingPayload
}

public actor ReceiptInbox {
  private let directoryURL: URL
  private let fileManager: FileManager
  private let encoder = JSONEncoder()
  private let decoder = JSONDecoder()

  public init(directoryURL: URL, fileManager: FileManager = .default) {
    self.directoryURL = directoryURL
    self.fileManager = fileManager
    encoder.dateEncodingStrategy = .iso8601
    decoder.dateDecodingStrategy = .iso8601
  }

  @discardableResult
  public func enqueue(
    data: Data,
    originalFileName: String,
    utTypeIdentifier: String,
    createdAt: Date = .now
  ) throws -> ReceiptInboxItem {
    try ensureDirectory()
    let id = UUID()
    let safeExtension = URL(fileURLWithPath: originalFileName).pathExtension.nilIfBlank ?? "data"
    let payloadFileName = "\(id.uuidString).\(safeExtension)"
    let metadataFileName = "\(id.uuidString).json"
    let item = ReceiptInboxItem(
      id: id,
      fileName: sanitizedDisplayName(originalFileName),
      utTypeIdentifier: utTypeIdentifier,
      createdAt: createdAt,
      payloadFileName: payloadFileName
    )
    try data.write(to: directoryURL.appendingPathComponent(payloadFileName), options: .atomic)
    let metadata = try encoder.encode(item)
    try metadata.write(to: directoryURL.appendingPathComponent(metadataFileName), options: .atomic)
    return item
  }

  public func pendingItems() throws -> [ReceiptInboxItem] {
    try ensureDirectory()
    let urls = try fileManager.contentsOfDirectory(
      at: directoryURL,
      includingPropertiesForKeys: nil,
      options: [.skipsHiddenFiles]
    )
    return
      try urls
      .filter { $0.pathExtension.lowercased() == "json" }
      .compactMap { url in
        let data = try Data(contentsOf: url)
        return try decoder.decode(ReceiptInboxItem.self, from: data)
      }
      .sorted { $0.createdAt > $1.createdAt }
  }

  public func payload(for item: ReceiptInboxItem) throws -> Data {
    let url = directoryURL.appendingPathComponent(item.payloadFileName)
    guard fileManager.fileExists(atPath: url.path) else { throw ReceiptInboxError.missingPayload }
    return try Data(contentsOf: url)
  }

  public func remove(_ item: ReceiptInboxItem) throws {
    let payloadURL = directoryURL.appendingPathComponent(item.payloadFileName)
    let metadataURL = directoryURL.appendingPathComponent("\(item.id.uuidString).json")
    if fileManager.fileExists(atPath: payloadURL.path) {
      try fileManager.removeItem(at: payloadURL)
    }
    if fileManager.fileExists(atPath: metadataURL.path) {
      try fileManager.removeItem(at: metadataURL)
    }
  }

  public func removeAll() throws {
    guard fileManager.fileExists(atPath: directoryURL.path) else { return }
    try fileManager.removeItem(at: directoryURL)
    try ensureDirectory()
  }

  private func ensureDirectory() throws {
    try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
  }

  private func sanitizedDisplayName(_ name: String) -> String {
    let value = URL(fileURLWithPath: name).lastPathComponent
      .trimmingCharacters(in: .whitespacesAndNewlines)
    return value.isEmpty ? "Receipt" : value
  }
}
