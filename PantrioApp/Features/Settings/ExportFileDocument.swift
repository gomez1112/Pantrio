import SwiftUI
import UniformTypeIdentifiers

struct ExportFileDocument: FileDocument {
  static var readableContentTypes: [UTType] { [.json, .commaSeparatedText, .plainText] }

  var data: Data

  init(data: Data = Data()) {
    self.data = data
  }

  init(configuration: ReadConfiguration) throws {
    data = configuration.file.regularFileContents ?? Data()
  }

  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: data)
  }
}
