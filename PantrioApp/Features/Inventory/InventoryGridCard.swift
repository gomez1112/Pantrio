import PantrioCore
import SwiftUI

struct InventoryGridCard: View {
  let batch: InventoryBatch

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .top) {
        FoodSymbolView(category: batch.category, size: 48)
        Spacer()
        SavedDateBadge(date: batch.expirationDate, kind: batch.expirationDateKind)
      }
      Text(batch.displayName)
        .font(.headline)
        .lineLimit(2)
      if let brand = batch.displayBrand {
        Text(brand)
          .font(.subheadline)
          .foregroundStyle(.secondary)
          .lineLimit(1)
      }
      Spacer(minLength: 0)
      HStack {
        QuantityText(quantity: batch.quantity, unit: batch.unit)
        Spacer()
        Label(batch.storageLocation.displayName, systemImage: batch.storageLocation.symbolName)
          .labelStyle(.iconOnly)
          .foregroundStyle(.secondary)
          .accessibilityLabel(batch.storageLocation.displayName)
      }
      .font(.caption)
    }
    .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
    .padding()
    .pantrioCard(cornerRadius: 16, tint: batch.category.pantrioTint)
    .contentShape(.rect)
    .accessibilityElement(children: .combine)
  }
}
