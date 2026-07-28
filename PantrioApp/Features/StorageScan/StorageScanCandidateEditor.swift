import PantrioCore
import SwiftUI

struct StorageScanCandidateEditor: View {
  @Binding private var candidate: VisualFoodCandidate
  @Environment(\.dismiss) private var dismiss
  @State private var draft: VisualFoodCandidate
  @FocusState private var focusedField: Field?

  private let dismissAfterConfirmation: Bool

  private enum Field: Hashable {
    case name
    case brand
    case quantity
    case barcode
    case notes
  }

  init(
    candidate: Binding<VisualFoodCandidate>,
    dismissAfterConfirmation: Bool = true
  ) {
    _candidate = candidate
    _draft = State(initialValue: candidate.wrappedValue)
    self.dismissAfterConfirmation = dismissAfterConfirmation
  }

  var body: some View {
    Form {
      suggestionSection
      productSection
      quantitySection
      existingInventorySection
      inventoryDetailsSection
      evidenceSection
      confirmationSection
    }
    .formStyle(.grouped)
    .navigationTitle(draft.trimmedName.isEmpty ? "Review Item" : draft.trimmedName)
    .toolbar {
      if dismissAfterConfirmation {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancel") { dismiss() }
        }
      }
      ToolbarItem(placement: .confirmationAction) {
        Button(dismissAfterConfirmation ? "Confirm" : "Apply Review") {
          saveReview()
        }
        .disabled(!canConfirm)
        .keyboardShortcut(.defaultAction)
      }
    }
    .onAppear {
      if draft.trimmedName.isEmpty { focusedField = .name }
    }
  }

  private var suggestionSection: some View {
    Section {
      Toggle("Include in inventory", isOn: $draft.isSelected)
      LabeledContent("Recognition confidence", value: draft.confidence.displayName)
      LabeledContent("Suggestion source", value: sourceDescription)

      if draft.isQuantityEstimated {
        Label("The visible quantity is an estimate.", systemImage: "number.circle")
          .foregroundStyle(.secondary)
      }
      if let uncertainty = draft.uncertaintyNote {
        Label(uncertainty, systemImage: "exclamationmark.bubble")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
    } header: {
      Text("Suggestion")
    } footer: {
      Text("Recognition confidence describes the draft suggestion, not freshness or food safety.")
    }
  }

  private var productSection: some View {
    Section("Product") {
      TextField("Item name", text: $draft.name)
        .focused($focusedField, equals: .name)
        .submitLabel(.next)
        .onSubmit { focusedField = .brand }
      TextField("Brand", text: optionalTextBinding(\.brand))
        .focused($focusedField, equals: .brand)
      TextField("Barcode", text: optionalTextBinding(\.barcode))
        .focused($focusedField, equals: .barcode)
        #if os(iOS)
          .keyboardType(.numberPad)
        #endif
      Picker("Category", selection: $draft.category) {
        ForEach(FoodCategory.allCases) { category in
          Label(category.displayName, systemImage: category.symbolName)
            .tag(category)
        }
      }
    }
  }

  private var quantitySection: some View {
    Section("Quantity & Location") {
      TextField(
        "Visible quantity",
        value: $draft.quantity,
        format: .number.precision(.fractionLength(0...2))
      )
      .focused($focusedField, equals: .quantity)
      #if os(iOS)
        .keyboardType(.decimalPad)
      #endif

      Picker("Unit", selection: $draft.unit) {
        ForEach(InventoryUnit.allCases) { unit in
          Text(unit.displayName).tag(unit)
        }
      }
      Picker("Storage location", selection: $draft.storageLocation) {
        ForEach(StorageLocation.allCases) { location in
          Label(location.displayName, systemImage: location.symbolName)
            .tag(location)
        }
      }
    }
  }

  @ViewBuilder
  private var existingInventorySection: some View {
    if draft.existingInventoryBatchID != nil {
      Section {
        if let existingQuantity = draft.existingQuantity {
          LabeledContent(
            "Currently tracked",
            value: "\(existingQuantity.formatted(.number.precision(.fractionLength(0...2)))) \(draft.unit.displayName)"
          )
        }
        Picker("How should Pantrio save this?", selection: $draft.importAction) {
          Text(StorageScanImportAction.replaceExistingQuantity.displayName)
            .tag(StorageScanImportAction.replaceExistingQuantity)
          Text(StorageScanImportAction.addSeparateBatch.displayName)
            .tag(StorageScanImportAction.addSeparateBatch)
          Text(StorageScanImportAction.skip.displayName)
            .tag(StorageScanImportAction.skip)
        }
        .pickerStyle(.menu)
      } header: {
        Text("Possible Existing Inventory")
      } footer: {
        Text("Replacing changes only one compatible active batch. Pantrio never merges or removes multiple dated batches from a photo scan.")
      }
    }
  }

  private var inventoryDetailsSection: some View {
    Section("Inventory Details") {
      DatePicker("Observed date", selection: $draft.purchaseDate, displayedComponents: .date)
      Toggle("Add a saved date", isOn: $draft.hasExpirationDate)
      if draft.hasExpirationDate {
        Picker("Date type", selection: $draft.expirationDateKind) {
          ForEach(ExpirationDateKind.allCases) { kind in
            Text(kind.displayName).tag(kind)
          }
        }
        DatePicker("Date", selection: $draft.expirationDate, displayedComponents: .date)
        Text("Saved dates organize inventory and are not food-safety guarantees.")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
      TextField("Notes", text: $draft.notes, axis: .vertical)
        .lineLimit(2...5)
        .focused($focusedField, equals: .notes)
    }
  }

  @ViewBuilder
  private var evidenceSection: some View {
    if !draft.recognizedText.isEmpty || draft.barcode != nil || !draft.sourcePhotoIDs.isEmpty {
      Section("Visible Evidence") {
        if let barcode = draft.barcode {
          LabeledContent("Barcode", value: barcode)
        }
        if !draft.sourcePhotoIDs.isEmpty {
          LabeledContent("Source photos", value: draft.sourcePhotoIDs.count.formatted())
        }
        ForEach(Array(draft.recognizedText.prefix(12).enumerated()), id: \.offset) { _, text in
          Text(text)
            .font(.caption.monospaced())
            .textSelection(.enabled)
        }
      }
    }
  }

  private var confirmationSection: some View {
    Section {
      Label(
        draft.isReviewed
          ? "These details were previously reviewed. Apply Review after making any changes."
          : "Apply Review only after checking the visible product and quantity.",
        systemImage: "checkmark.shield"
      )
      .font(.subheadline)
    } footer: {
      Text("No image suggestion is saved automatically. Applying the review marks this item as confirmed.")
    }
  }

  private var canConfirm: Bool {
    guard draft.isSelected, draft.importAction != .skip else { return true }
    return !draft.trimmedName.isEmpty && draft.quantity > .zero
  }

  private var sourceDescription: String {
    switch draft.source {
    case .foundationModel: "On-device visual understanding"
    case .visionBarcode: "Visible barcode"
    case .visionText: "Visible label text"
    case .localProductMatch: "Known product match"
    case .userAdded: "Added during review"
    }
  }

  private func saveReview() {
    draft.name = draft.trimmedName
    draft.brand = draft.brand?.nilIfBlank
    draft.barcode = draft.barcode.flatMap { BarcodeNormalizer.normalize($0)?.digits }

    if draft.existingInventoryBatchID == nil,
      draft.importAction == .replaceExistingQuantity
    {
      draft.importAction = .addSeparateBatch
    }

    draft.isReviewed = draft.isSelected
      && draft.importAction != .skip
      && !draft.trimmedName.isEmpty
      && draft.quantity > .zero
    candidate = draft

    if dismissAfterConfirmation {
      dismiss()
    }
  }

  private func optionalTextBinding(
    _ keyPath: WritableKeyPath<VisualFoodCandidate, String?>
  ) -> Binding<String> {
    Binding {
      draft[keyPath: keyPath] ?? ""
    } set: { newValue in
      draft[keyPath: keyPath] = newValue.nilIfBlank
    }
  }
}
