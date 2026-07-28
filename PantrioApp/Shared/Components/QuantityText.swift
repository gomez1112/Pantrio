import PantrioCore
import SwiftUI

struct QuantityText: View {
  let quantity: Decimal
  let unit: InventoryUnit

  var body: some View {
    let name = quantity == 1 ? unit.displayName : unit.pluralDisplayName
    Text("\(quantity.formattedQuantity()) \(name)")
      .monospacedDigit()
      .accessibilityLabel("Quantity \(quantity.formattedQuantity()) \(name)")
  }
}
