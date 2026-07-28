import AppIntents
import PantrioCore

struct AddShoppingListItemIntent: AppIntent {
  static let title: LocalizedStringResource = "Add to Shopping List"
  static let description = IntentDescription("Adds an item to Pantrio's active shopping list.")

  @Parameter(title: "Item", requestValueDialog: "What should I add to the shopping list?")
  var name: String

  @Parameter(title: "Quantity", default: 1, inclusiveRange: (lowerBound: 0.01, upperBound: 10_000))
  var quantity: Double

  @Parameter(title: "Unit", default: .item)
  var unit: InventoryUnitIntentValue

  static var parameterSummary: some ParameterSummary {
    Summary("Add \(\.$name) to my shopping list") {
      \.$quantity
      \.$unit
    }
  }

  func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
    let store = try await IntentDataProvider.shared.dataStore()
    _ = try await store.addShoppingItem(
      name: name,
      quantity: IntentDecimal.quantity(Decimal(quantity)),
      unit: unit.domainValue
    )
    return .result(value: name, dialog: "Added \(name) to your shopping list.")
  }
}
