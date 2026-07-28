#if canImport(SwiftData)
  import Foundation
  import SwiftData

  extension PantrioDataStore {
    public func importVisualInventory(
      _ commands: [VisualInventoryImportCommand],
      householdID: UUID? = nil,
      importedAt: Date = .now
    ) throws -> VisualInventoryImportResult {
      let selected = commands.filter { $0.action != .skip }
      guard !selected.isEmpty else { throw VisualInventoryImportError.noSelectedItems }

      let households = try modelContext.fetch(FetchDescriptor<Household>())
      let existingHousehold: Household?
      if let householdID {
        guard let matchedHousehold = households.first(where: { $0.id == householdID }) else {
          throw VisualInventoryImportError.householdNotFound
        }
        existingHousehold = matchedHousehold
      } else {
        existingHousehold = households.first
      }

      let allBatches = try modelContext.fetch(FetchDescriptor<InventoryBatch>())
      let batches = allBatches.filter { batch in
        guard let existingHousehold else { return batch.household == nil }
        return batch.household?.id == existingHousehold.id || batch.household == nil
      }
      var replacementTargets: Set<UUID> = []
      for command in selected {
        try InputValidation.validateInventoryEntry(
          name: command.name,
          quantity: command.quantity,
          price: nil,
          lowStockThreshold: nil
        )
        guard command.action == .replaceExistingQuantity else { continue }
        guard let batchID = command.existingInventoryBatchID,
          let batch = batches.first(where: { $0.id == batchID })
        else { throw VisualInventoryImportError.existingBatchNotFound }
        guard batch.isActive else { throw VisualInventoryImportError.existingBatchNotActive }
        guard replacementTargets.insert(batchID).inserted else {
          throw VisualInventoryImportError.duplicateExistingBatchTarget
        }
      }

      let household = existingHousehold ?? {
        let created = Household()
        modelContext.insert(created)
        return created
      }()

      var knownItems = try modelContext.fetch(FetchDescriptor<FoodItem>()).filter {
        $0.household?.id == household.id || $0.household == nil
      }
      var createdBatchIDs: [UUID] = []
      var adjustedBatchIDs: [UUID] = []
      var createdFoodItemIDs: [UUID] = []
      var reusedFoodItemIDs: [UUID] = []

      for command in selected {
        let explicitMatch = command.matchedFoodItemID.flatMap { id in
          knownItems.first(where: { $0.id == id })
        }
        let duplicateMatch = DuplicateProductDetector.bestMatch(
          for: ProductIdentity(
            name: command.name,
            brand: command.brand,
            barcode: command.barcode
          ),
          among: knownItems.map(\.snapshot)
        ).flatMap { match in
          knownItems.first(where: { $0.id == match.itemID })
        }

        let foodItem: FoodItem
        if let existing = explicitMatch ?? duplicateMatch {
          foodItem = existing
          if existing.household == nil { existing.household = household }
          if existing.barcode == nil, let barcode = command.barcode {
            existing.updateIdentity(name: existing.name, brand: existing.brand, barcode: barcode)
          }
          reusedFoodItemIDs.append(existing.id)
        } else {
          let created = FoodItem(
            name: command.name,
            brand: command.brand,
            barcode: command.barcode,
            category: command.category,
            defaultStorageLocation: command.storageLocation,
            defaultUnit: command.unit,
            household: household
          )
          modelContext.insert(created)
          knownItems.append(created)
          createdFoodItemIDs.append(created.id)
          foodItem = created
        }

        switch command.action {
        case .addSeparateBatch:
          let batch = InventoryBatch(
            foodItem: foodItem,
            itemNameSnapshot: foodItem.name,
            brandSnapshot: foodItem.brand,
            category: command.category,
            quantity: command.quantity,
            unit: command.unit,
            storageLocation: command.storageLocation,
            purchaseDate: command.inventoryDate,
            expirationDate: command.expirationDate,
            expirationDateKind: command.expirationDateKind,
            notes: command.note,
            createdAt: importedAt,
            lastModifiedAt: importedAt,
            household: household
          )
          modelContext.insert(batch)
          createdBatchIDs.append(batch.id)

        case .replaceExistingQuantity:
          guard let batchID = command.existingInventoryBatchID,
            let batch = batches.first(where: { $0.id == batchID })
          else { throw VisualInventoryImportError.existingBatchNotFound }
          guard batch.isActive else { throw VisualInventoryImportError.existingBatchNotActive }

          if batch.household == nil { batch.household = household }
          batch.foodItem = foodItem
          batch.itemNameSnapshot = foodItem.name
          batch.brandSnapshot = foodItem.brand
          batch.category = command.category
          batch.unit = command.unit
          batch.storageLocation = command.storageLocation
          let currentEstimatedValue = batch.estimatedValue
          let adjustment = try batch.replaceQuantity(with: command.quantity, at: importedAt)
          if adjustment.newQuantity < adjustment.previousQuantity {
            let estimatedValue = estimatedAdjustmentValue(
              removedQuantity: adjustment.eventQuantity,
              previousQuantity: adjustment.previousQuantity,
              previousEstimatedValue: currentEstimatedValue
            )
            let record = WasteRecord(
              inventoryBatch: batch,
              itemNameSnapshot: batch.displayName,
              category: batch.category,
              storageLocation: batch.storageLocation,
              quantity: adjustment.eventQuantity,
              unit: batch.unit,
              date: importedAt,
              reason: .adjusted,
              estimatedValue: estimatedValue,
              note: "Quantity reconciled after a reviewed storage photo.",
              household: household
            )
            modelContext.insert(record)
          }
          if let expirationDate = command.expirationDate {
            batch.expirationDate = expirationDate
            batch.expirationDateKind = command.expirationDateKind
          }
          if let note = command.note { batch.notes = note }
          adjustedBatchIDs.append(batch.id)

        case .skip:
          break
        }
      }

      try modelContext.save()
      return VisualInventoryImportResult(
        createdBatchIDs: orderedUnique(createdBatchIDs),
        adjustedBatchIDs: orderedUnique(adjustedBatchIDs),
        createdFoodItemIDs: orderedUnique(createdFoodItemIDs),
        reusedFoodItemIDs: orderedUnique(reusedFoodItemIDs),
        skippedCount: commands.filter { $0.action == .skip }.count
      )
    }

    private func estimatedAdjustmentValue(
      removedQuantity: Decimal,
      previousQuantity: Decimal,
      previousEstimatedValue: Decimal?
    ) -> Decimal? {
      guard previousQuantity > .zero,
        let previousEstimatedValue,
        let ratio = DecimalSupport.divided(removedQuantity, by: previousQuantity)
      else { return nil }
      return DecimalSupport.rounded(
        DecimalSupport.multiplied(previousEstimatedValue, by: ratio)
      )
    }

    private func orderedUnique(_ values: [UUID]) -> [UUID] {
      var seen: Set<UUID> = []
      return values.filter { seen.insert($0).inserted }
    }
  }

  public enum VisualInventoryImportError: LocalizedError, Sendable {
    case noSelectedItems
    case householdNotFound
    case existingBatchNotFound
    case existingBatchNotActive
    case duplicateExistingBatchTarget

    public var errorDescription: String? {
      switch self {
      case .noSelectedItems:
        "Select at least one reviewed item to add."
      case .householdNotFound:
        "The selected household is no longer available. Reopen Scan a Space and try again."
      case .existingBatchNotFound:
        "The inventory batch selected for updating could not be found. Choose a new batch instead."
      case .existingBatchNotActive:
        "The inventory batch selected for updating is no longer active. Choose a new batch instead."
      case .duplicateExistingBatchTarget:
        "Two suggestions are trying to replace the same inventory batch. Merge or exclude one before saving."
      }
    }
  }
#endif
