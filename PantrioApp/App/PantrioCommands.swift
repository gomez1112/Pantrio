import SwiftUI

struct PantrioCommands: Commands {
  let appModel: AppModel

  var body: some Commands {
    CommandGroup(after: .newItem) {
      Button("Quick Add Item") { appModel.present(.quickEntry) }
        .keyboardShortcut("n", modifiers: [.command])
      Button("Detailed Item Entry") { appModel.present(.manualEntry) }
        .keyboardShortcut("n", modifiers: [.command, .shift])
      Divider()
      Button("Scan Barcode") { appModel.present(.barcode) }
        .keyboardShortcut("b", modifiers: [.command, .shift])
      Button("Scan a Space") { appModel.present(.storageScan) }
        .keyboardShortcut("s", modifiers: [.command, .option])
      Button("Import Receipt") { appModel.present(.receipt) }
        .keyboardShortcut("r", modifiers: [.command, .shift])
      Button("Add Shopping Item") { appModel.present(.shoppingItem) }
        .keyboardShortcut("l", modifiers: [.command, .shift])
    }

    CommandMenu("Navigate") {
      ForEach(AppSection.allCases) { section in
        Button(section.title) { appModel.open(section) }
      }
    }
  }
}
