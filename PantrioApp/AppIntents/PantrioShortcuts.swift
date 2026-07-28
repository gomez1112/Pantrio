import AppIntents

struct PantrioShortcuts: AppShortcutsProvider {
  @AppShortcutsBuilder
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: AddItemToRefrigeratorIntent(),
      phrases: [
        "Add food to my refrigerator in \(.applicationName)",
        "Put an item in my refrigerator using \(.applicationName)",
      ],
      shortTitle: "Add to Refrigerator",
      systemImageName: "refrigerator"
    )

    AppShortcut(
      intent: AddItemToPantryIntent(),
      phrases: [
        "Add food to my pantry in \(.applicationName)",
        "Put an item in my pantry using \(.applicationName)",
      ],
      shortTitle: "Add to Pantry",
      systemImageName: "cabinet"
    )

    AppShortcut(
      intent: AddShoppingListItemIntent(),
      phrases: [
        "Add something to my \(.applicationName) shopping list",
        "Update my shopping list in \(.applicationName)",
      ],
      shortTitle: "Add Shopping Item",
      systemImageName: "cart.badge.plus"
    )

    AppShortcut(
      intent: FindExpiringSoonIntent(),
      phrases: [
        "What is expiring this week in \(.applicationName)",
        "Show food to use soon in \(.applicationName)",
      ],
      shortTitle: "Find Expiring Food",
      systemImageName: "calendar.badge.exclamationmark"
    )

    AppShortcut(
      intent: StartBarcodeScanIntent(),
      phrases: [
        "Scan a barcode with \(.applicationName)",
        "Open the barcode scanner in \(.applicationName)",
      ],
      shortTitle: "Scan Barcode",
      systemImageName: "barcode.viewfinder"
    )

    AppShortcut(
      intent: StartStorageScanIntent(),
      phrases: [
        "Scan my refrigerator with \(.applicationName)",
        "Scan my pantry in \(.applicationName)",
      ],
      shortTitle: "Scan a Space",
      systemImageName: "camera.viewfinder"
    )

    AppShortcut(
      intent: StartReceiptScanIntent(),
      phrases: [
        "Scan a grocery receipt with \(.applicationName)",
        "Import a receipt in \(.applicationName)",
      ],
      shortTitle: "Scan Receipt",
      systemImageName: "doc.viewfinder"
    )
  }
}
