import PantrioCore
import SwiftUI

struct ReceiptLineReviewView: View {
  @Binding var line: ReceiptReviewLine
  let currencyCode: String
  let canMergeWithPrevious: Bool
  let onMerge: () -> Void
  let onRemove: () -> Void

  var body: some View {
    DisclosureGroup {
      VStack(alignment: .leading, spacing: 12) {
        TextField("Item name", text: $line.name)
          .textFieldStyle(.roundedBorder)

        HStack {
          TextField(
            "Quantity", value: $line.quantity, format: .number.precision(.fractionLength(0...3))
          )
          .textFieldStyle(.roundedBorder)
          Picker("Unit", selection: $line.unit) {
            ForEach(InventoryUnit.allCases) { unit in
              Text(unit.displayName).tag(unit)
            }
          }
        }

        HStack {
          TextField(
            "Unit price", value: $line.unitPrice, format: .number.precision(.fractionLength(0...2))
          )
          .textFieldStyle(.roundedBorder)
          TextField(
            "Line total", value: $line.totalPrice, format: .number.precision(.fractionLength(0...2))
          )
          .textFieldStyle(.roundedBorder)
        }

        Picker("Category", selection: $line.category) {
          ForEach(FoodCategory.allCases) { category in
            Label(category.displayName, systemImage: category.symbolName).tag(category)
          }
        }

        if line.canAddToInventory {
          Toggle("Add this item to inventory", isOn: $line.addToInventory)
          if line.addToInventory {
            Picker("Storage location", selection: $line.storageLocation) {
              ForEach(StorageLocation.allCases) { location in
                Label(location.displayName, systemImage: location.symbolName).tag(location)
              }
            }
            Toggle("Add a saved date", isOn: $line.hasExpirationDate)
            if line.hasExpirationDate {
              Picker("Date type", selection: $line.expirationDateKind) {
                ForEach(ExpirationDateKind.allCases) { kind in
                  Text(kind.displayName).tag(kind)
                }
              }
              DatePicker("Date", selection: $line.expirationDate, displayedComponents: .date)
            }
          }
        }

        Text("Recognized as: \(line.rawText)")
          .font(.caption)
          .foregroundStyle(.secondary)
          .textSelection(.enabled)

        HStack {
          if canMergeWithPrevious {
            Button("Merge with Previous", action: onMerge)
          }
          Spacer()
          Button("Remove", role: .destructive, action: onRemove)
        }
      }
      .padding(.vertical, 8)
    } label: {
      HStack(alignment: .firstTextBaseline, spacing: 10) {
        Toggle("Include \(line.name)", isOn: $line.included)
          .labelsHidden()
        VStack(alignment: .leading, spacing: 3) {
          Text(line.name.isEmpty ? "Unnamed item" : line.name)
            .font(.headline)
          HStack(spacing: 6) {
            Text(line.totalPrice.formattedCurrency(code: currencyCode))
            if line.needsAttention {
              Label("Review", systemImage: "exclamationmark.circle.fill")
                .foregroundStyle(.orange)
            }
          }
          .font(.caption)
          .foregroundStyle(.secondary)
        }
        Spacer()
      }
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(
      "\(line.name), \(line.totalPrice.formattedCurrency(code: currencyCode)), \(line.confidenceLevel.displayName) confidence"
    )
    .contextMenu {
      if canMergeWithPrevious {
        Button("Merge with Previous", action: onMerge)
      }
      Button("Remove", role: .destructive, action: onRemove)
    }
  }
}
