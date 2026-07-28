import PantrioCore
import SwiftUI

struct PurchaseDetailView: View {
  let purchase: Purchase

  var body: some View {
    List {
      Section("Summary") {
        LabeledContent(
          "Store", value: purchase.store?.name ?? purchase.storeName.nilIfBlank ?? "Not recorded")
        LabeledContent("Date") {
          Text(purchase.purchaseDate, format: .dateTime.month(.wide).day().year())
        }
        LabeledContent("Import method", value: purchase.importMethod.displayName)
        LabeledContent(
          "Subtotal", value: purchase.subtotal.formattedCurrency(code: purchase.currencyCode))
        LabeledContent("Tax", value: purchase.tax.formattedCurrency(code: purchase.currencyCode))
        LabeledContent(
          "Discounts", value: purchase.discounts.formattedCurrency(code: purchase.currencyCode))
        LabeledContent(
          "Total", value: purchase.total.formattedCurrency(code: purchase.currencyCode)
        )
        .fontWeight(.semibold)
        if !purchase.isBalanced {
          Label(
            "Saved amounts do not fully reconcile. Review the receipt details.",
            systemImage: "exclamationmark.triangle"
          )
          .foregroundStyle(.orange)
        }
      }

      Section("Items") {
        ForEach(purchase.lineItems) { line in
          VStack(alignment: .leading, spacing: 5) {
            HStack {
              Text(line.normalizedItemName)
                .font(.headline)
              Spacer()
              Text(line.totalPrice.formattedCurrency(code: purchase.currencyCode))
                .monospacedDigit()
            }
            HStack {
              QuantityText(quantity: line.quantity, unit: line.unit)
              Text("• \(line.category.displayName)")
              if !line.wasReviewed {
                Text("Needs review")
                  .foregroundStyle(.orange)
              }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            if line.rawReceiptDescription != line.normalizedItemName {
              Text(line.rawReceiptDescription)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            }
          }
          .accessibilityElement(children: .combine)
        }
      }

      if let text = purchase.recognizedReceiptText {
        Section("Recognized Receipt Text") {
          Text(text)
            .font(.system(.caption, design: .monospaced))
            .textSelection(.enabled)
        }
      }

      if purchase.retainsOriginalReceipt {
        Section("Original Receipt") {
          Label(
            "The original receipt is retained locally or in the household's private iCloud data.",
            systemImage: "doc.text.image")
        }
      }
    }
    .navigationTitle(purchase.store?.name ?? purchase.storeName.nilIfBlank ?? "Purchase")
  }
}
