import PantrioCore
import SwiftUI

struct InventoryRow: View {
  let batch: InventoryBatch

  var body: some View {
    HStack(spacing: 12) {
      FoodSymbolView(category: batch.category)
      VStack(alignment: .leading, spacing: 4) {
        Text(batch.displayName)
          .font(.headline)
        if let brand = batch.displayBrand {
          Text(brand)
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        HStack(spacing: 8) {
          QuantityText(quantity: batch.quantity, unit: batch.unit)
          Text("•")
            .foregroundStyle(.tertiary)
          Text(batch.storageLocation.displayName)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
      }
      Spacer(minLength: 8)
      SavedDateBadge(date: batch.expirationDate, kind: batch.expirationDateKind)
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
    .accessibilityHint("Open inventory details")
  }
}
