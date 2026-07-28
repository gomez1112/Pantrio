import PantrioCore
import SwiftUI

struct ReceiptReviewView: View {
  @Bindable var state: ReceiptReviewState
  let isSaving: Bool
  let onCancel: () -> Void
  let onSave: () -> Void

  var body: some View {
    Form {
      reviewNotice
      metadataSection
      lineItemsSection
      retentionSection
      recognizedTextSection
    }
    .formStyle(.grouped)
    .navigationTitle("Review Receipt")
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Start Over", action: onCancel)
      }
      ToolbarItem(placement: .confirmationAction) {
        Button("Save Purchase", action: onSave)
          .disabled(!state.canSave || isSaving)
          .keyboardShortcut(.defaultAction)
      }
    }
    .interactiveDismissDisabled(isSaving)
  }

  private var reviewNotice: some View {
    Section {
      Label {
        VStack(alignment: .leading, spacing: 4) {
          Text("Confirm imported details")
            .font(.headline)
          Text(
            "Receipt recognition can make mistakes. Review names, prices, quantities, and totals before saving."
          )
          .font(.subheadline)
        }
      } icon: {
        Image(systemName: "checklist")
      }

      if !state.warnings.isEmpty {
        ForEach(state.warnings, id: \.self) { warning in
          Label(warning, systemImage: "exclamationmark.triangle")
            .foregroundStyle(.orange)
        }
      }
    }
  }

  private var metadataSection: some View {
    Section("Purchase") {
      TextField("Store name", text: $state.storeName)
      DatePicker("Purchase date", selection: $state.purchaseDate, displayedComponents: .date)
      HStack {
        TextField(
          "Subtotal", value: $state.subtotal, format: .number.precision(.fractionLength(0...2)))
        TextField("Tax", value: $state.tax, format: .number.precision(.fractionLength(0...2)))
      }
      HStack {
        TextField(
          "Discounts", value: $state.discounts, format: .number.precision(.fractionLength(0...2)))
        TextField("Total", value: $state.total, format: .number.precision(.fractionLength(0...2)))
      }
      Button("Recalculate from Included Lines") {
        state.useCalculatedAmounts()
      }
      LabeledContent("Calculated total") {
        Text(state.calculatedTotal.formattedCurrency(code: state.currencyCode))
      }
      if state.total != state.calculatedTotal {
        Label(
          "The entered total differs from subtotal minus discounts plus tax.",
          systemImage: "equal.circle"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
      }
    }
  }

  private var lineItemsSection: some View {
    Section {
      ForEach(Array(state.lines.indices), id: \.self) { index in
        ReceiptLineReviewView(
          line: $state.lines[index],
          currencyCode: state.currencyCode,
          canMergeWithPrevious: index > 0,
          onMerge: { state.mergeWithPrevious(state.lines[index].id) },
          onRemove: { state.remove(state.lines[index].id) }
        )
      }
    } header: {
      HStack {
        Text("Detected Items")
        Spacer()
        if state.lowConfidenceCount > 0 {
          Text("\(state.lowConfidenceCount) to review")
            .foregroundStyle(.orange)
        }
      }
    } footer: {
      Text(
        "Choose which products should become inventory batches. Discounts remain part of the purchase but are never added to inventory."
      )
    }
  }

  private var retentionSection: some View {
    Section("Original Receipt") {
      Toggle("Retain original image or PDF", isOn: $state.retainsOriginalReceipt)
      Text(
        state.retainsOriginalReceipt
          ? "The original document is stored with the purchase and may sync through your private iCloud database."
          : "Only confirmed fields and recognized text are stored. The imported document is discarded after saving."
      )
      .font(.caption)
      .foregroundStyle(.secondary)
    }
  }

  private var recognizedTextSection: some View {
    Section {
      DisclosureGroup("Show recognized text") {
        Text(state.recognizedText)
          .font(.system(.caption, design: .monospaced))
          .textSelection(.enabled)
      }
    }
  }
}
