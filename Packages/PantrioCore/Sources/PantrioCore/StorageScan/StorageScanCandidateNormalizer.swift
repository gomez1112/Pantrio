import Foundation

public enum StorageScanCandidateNormalizer {
  public static func normalize(
    _ rawCandidates: [RawVisualFoodCandidate],
    location: StorageLocation,
    knownProducts: [FoodItemSnapshot],
    now: Date = .now
  ) -> [VisualFoodCandidate] {
    let normalized = rawCandidates.compactMap { raw in
      normalize(raw, location: location, knownProducts: knownProducts, now: now)
    }

    return mergeCandidates(normalized)
      .sorted {
        if $0.confidence != $1.confidence { return $0.confidence > $1.confidence }
        return $0.name.localizedStandardCompare($1.name) == .orderedAscending
      }
  }

  public static func unit(from hint: String?) -> InventoryUnit {
    guard let hint = hint?.normalizedProductName.nilIfBlank else { return .item }
    let aliases: [(InventoryUnit, Set<String>)] = [
      (.item, ["item", "items", "piece", "pieces", "each", "ea", "unit"]),
      (.package, ["package", "packages", "pack", "packs", "pkg"]),
      (.bottle, ["bottle", "bottles"]),
      (.can, ["can", "cans", "tin", "tins"]),
      (.carton, ["carton", "cartons"]),
      (.bag, ["bag", "bags", "pouch", "pouches"]),
      (.box, ["box", "boxes"]),
      (.pound, ["pound", "pounds", "lb", "lbs"]),
      (.ounce, ["ounce", "ounces", "oz"]),
      (.kilogram, ["kilogram", "kilograms", "kg"]),
      (.gram, ["gram", "grams", "g"]),
      (.liter, ["liter", "liters", "litre", "litres", "l"]),
      (.milliliter, ["milliliter", "milliliters", "millilitre", "ml"]),
      (.gallon, ["gallon", "gallons", "gal"]),
      (.cup, ["cup", "cups"]),
      (.serving, ["serving", "servings"]),
    ]
    return aliases.first(where: { $0.1.contains(hint) })?.0 ?? .item
  }

  public static func category(from hint: String?) -> FoodCategory {
    guard let hint = hint?.normalizedProductName.nilIfBlank else { return .other }
    let aliases: [(FoodCategory, Set<String>)] = [
      (.produce, ["produce", "fruit", "fruits", "vegetable", "vegetables"]),
      (.dairy, ["dairy", "milk", "cheese", "yogurt", "yoghurt", "eggs"]),
      (.meat, ["meat", "poultry", "chicken", "beef", "pork"]),
      (.seafood, ["seafood", "fish", "shellfish"]),
      (.bakery, ["bakery", "bread", "pastry", "pastries"]),
      (.grains, ["grain", "grains", "pasta", "rice", "cereal"]),
      (.cannedGoods, ["canned", "canned goods", "can", "tinned"]),
      (.frozen, ["frozen", "freezer"]),
      (.snacks, ["snack", "snacks", "chips", "candy"]),
      (.beverages, ["beverage", "beverages", "drink", "drinks", "juice", "soda"]),
      (.condiments, ["condiment", "condiments", "sauce", "dressing"]),
      (.spices, ["spice", "spices", "seasoning", "herbs"]),
      (.household, ["household", "cleaning", "paper goods"]),
    ]
    return aliases.first(where: { $0.1.contains(hint) })?.0 ?? .other
  }

  public static func decimal(from text: String?) -> Decimal? {
    guard let text = text?.lowercased().nilIfBlank else { return nil }
    let cleaned = text.map { character -> Character in
      character.isNumber || character == "." || character == "," ? character : " "
    }
    guard let firstToken = String(cleaned).split(separator: " ").first else { return nil }
    let token = String(firstToken).replacingOccurrences(of: ",", with: ".")
    guard let value = Decimal(string: token), value > .zero else { return nil }
    return value
  }

  public static func confidence(from score: Double) -> ConfidenceLevel {
    if score >= 0.78 { return .high }
    if score >= 0.48 { return .medium }
    return .low
  }

  public static func mergeCandidates(
    _ candidates: [VisualFoodCandidate]
  ) -> [VisualFoodCandidate] {
    var order: [String] = []
    var merged: [String: VisualFoodCandidate] = [:]

    for candidate in candidates {
      let key = mergeKey(for: candidate)
      guard var current = merged[key] else {
        order.append(key)
        merged[key] = candidate
        continue
      }

      // An overview and a shelf close-up can show the same package. Use the
      // largest observed count instead of summing and require confirmation.
      current.quantity = max(current.quantity, candidate.quantity)
      current.confidence = max(current.confidence, candidate.confidence)
      current.recognizedText = orderedUnique(current.recognizedText + candidate.recognizedText)
      current.sourcePhotoIDs = orderedUnique(current.sourcePhotoIDs + candidate.sourcePhotoIDs)
      current.matchedFoodItemID = current.matchedFoodItemID ?? candidate.matchedFoodItemID
      current.barcode = current.barcode ?? candidate.barcode
      current.brand = current.brand ?? candidate.brand
      current.isSelected = current.isSelected || candidate.isSelected
      current.isReviewed = current.isReviewed && candidate.isReviewed
      current.isQuantityEstimated = current.isQuantityEstimated || candidate.isQuantityEstimated
      current.uncertaintyNote = combinedNote(current.uncertaintyNote, candidate.uncertaintyNote)

      if current.sourcePhotoIDs.count > 1 {
        current.isQuantityEstimated = true
        current.isReviewed = false
        current.uncertaintyNote = combinedNote(
          current.uncertaintyNote,
          "This product appears in more than one photo. Confirm that it was not counted twice."
        )
      }
      merged[key] = current
    }

    return order.compactMap { merged[$0] }
  }

  private static func normalize(
    _ raw: RawVisualFoodCandidate,
    location: StorageLocation,
    knownProducts: [FoodItemSnapshot],
    now: Date
  ) -> VisualFoodCandidate? {
    guard raw.isClearlyFoodOrBeverage else { return nil }
    let proposedName = raw.proposedName.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !proposedName.isEmpty else { return nil }

    let normalizedBarcode = raw.barcode.flatMap { BarcodeNormalizer.normalize($0)?.digits }
    let identity = ProductIdentity(
      name: proposedName,
      brand: raw.proposedBrand?.nilIfBlank,
      barcode: normalizedBarcode
    )
    let match = DuplicateProductDetector.bestMatch(for: identity, among: knownProducts)
    let known = match.flatMap { productMatch in
      knownProducts.first(where: { $0.id == productMatch.itemID })
    }

    let visibleQuantity = raw.visibleQuantity.flatMap { $0 > .zero ? $0 : nil }
    let quantity = visibleQuantity ?? 1
    let parsedUnit = unit(from: raw.unitHint)
    let parsedCategory = category(from: raw.categoryHint)
    let candidateConfidence = match?.matchedByBarcode == true
      ? ConfidenceLevel.high
      : confidence(from: raw.confidenceScore)

    return VisualFoodCandidate(
      name: known?.name ?? proposedName,
      brand: known?.brand ?? raw.proposedBrand,
      barcode: normalizedBarcode ?? known?.barcode,
      quantity: quantity,
      unit: parsedUnit == .item ? (known?.defaultUnit ?? .item) : parsedUnit,
      category: parsedCategory == .other ? (known?.category ?? .other) : parsedCategory,
      storageLocation: location,
      confidence: candidateConfidence,
      uncertaintyNote: raw.uncertaintyNote,
      recognizedText: orderedUnique(raw.recognizedText),
      sourcePhotoIDs: orderedUnique(raw.sourcePhotoIDs),
      source: match == nil ? raw.source : .localProductMatch,
      matchedFoodItemID: known?.id,
      isQuantityEstimated: visibleQuantity == nil,
      isSelected: candidateConfidence != .low,
      isReviewed: false,
      purchaseDate: now
    )
  }

  private static func mergeKey(for candidate: VisualFoodCandidate) -> String {
    if let barcode = candidate.barcode,
      let normalized = BarcodeNormalizer.normalize(barcode)
    {
      return "barcode:\(normalized.canonicalValue)"
    }
    return [
      "name:\(candidate.name.normalizedProductName)",
      "brand:\(candidate.brand?.normalizedProductName ?? "")",
      "location:\(candidate.storageLocation.rawValue)",
      "unit:\(candidate.unit.rawValue)",
    ].joined(separator: "|")
  }

  private static func combinedNote(_ first: String?, _ second: String?) -> String? {
    let notes = orderedUnique([first, second].compactMap { $0?.nilIfBlank })
    return notes.isEmpty ? nil : notes.joined(separator: " ")
  }

  private static func orderedUnique<T: Hashable>(_ values: [T]) -> [T] {
    var seen: Set<T> = []
    return values.filter { seen.insert($0).inserted }
  }
}

public enum StorageScanEvidenceCandidateBuilder {
  public static func makeCandidates(
    evidence: [StorageScanPhotoEvidence],
    knownProducts: [FoodItemSnapshot],
    location: StorageLocation,
    now: Date = .now
  ) -> [VisualFoodCandidate] {
    var rawCandidates: [RawVisualFoodCandidate] = []

    for photo in evidence {
      for barcode in photo.barcodes {
        if let product = knownProducts.first(where: {
          BarcodeNormalizer.matches($0.barcode, barcode)
        }) {
          rawCandidates.append(
            RawVisualFoodCandidate(
              proposedName: product.name,
              proposedBrand: product.brand,
              barcode: barcode,
              visibleQuantity: 1,
              unitHint: product.defaultUnit.rawValue,
              categoryHint: product.category.rawValue,
              confidenceScore: 0.95,
              uncertaintyNote: "A visible barcode matched a product already known to Pantrio.",
              recognizedText: photo.recognizedText.map(\.text),
              sourcePhotoIDs: [photo.photoID],
              source: .visionBarcode
            )
          )
        } else {
          rawCandidates.append(
            RawVisualFoodCandidate(
              proposedName: "Scanned product",
              barcode: barcode,
              visibleQuantity: 1,
              confidenceScore: 0.35,
              uncertaintyNote: "A barcode was detected, but Pantrio does not know this product yet. Enter its name before adding it.",
              recognizedText: photo.recognizedText.map(\.text),
              sourcePhotoIDs: [photo.photoID],
              source: .visionBarcode
            )
          )
        }
      }

      let joinedText = photo.recognizedText.map(\.text).joined(separator: " ").normalizedProductName
      guard !joinedText.isEmpty else { continue }
      for product in knownProducts where product.name.normalizedProductName.count >= 4 {
        guard joinedText.contains(product.name.normalizedProductName) else { continue }
        rawCandidates.append(
          RawVisualFoodCandidate(
            proposedName: product.name,
            proposedBrand: product.brand,
            barcode: product.barcode,
            visibleQuantity: 1,
            unitHint: product.defaultUnit.rawValue,
            categoryHint: product.category.rawValue,
            confidenceScore: 0.68,
            uncertaintyNote: "Visible label text resembles a product already known to Pantrio.",
            recognizedText: photo.recognizedText.map(\.text),
            sourcePhotoIDs: [photo.photoID],
            source: .visionText
          )
        )
      }
    }

    return StorageScanCandidateNormalizer.normalize(
      rawCandidates,
      location: location,
      knownProducts: knownProducts,
      now: now
    )
  }
}

public enum StorageScanInventoryReconciler {
  public static func attachExistingInventory(
    to candidates: [VisualFoodCandidate],
    activeInventory: [InventoryBatchSnapshot]
  ) -> [VisualFoodCandidate] {
    candidates.map { candidate in
      let matches = activeInventory.filter { batch in
        guard batch.status == .available || batch.status == .low else { return false }
        guard batch.storageLocation == candidate.storageLocation, batch.unit == candidate.unit else {
          return false
        }
        if let foodItemID = candidate.matchedFoodItemID {
          return batch.foodItemID == foodItemID
        }
        return batch.name.normalizedProductName == candidate.name.normalizedProductName
          && (batch.brand?.normalizedProductName ?? "")
            == (candidate.brand?.normalizedProductName ?? "")
      }

      // Multiple dated batches stay separate so a scan cannot erase expiration history.
      if matches.count > 1 {
        var updated = candidate
        let note = "Pantrio already tracks multiple dated batches for this item. Confirm whether this visible quantity should be added as a separate batch."
        updated.existingInventoryBatchID = nil
        updated.existingQuantity = nil
        updated.importAction = .addSeparateBatch
        updated.uncertaintyNote = [updated.uncertaintyNote?.nilIfBlank, note]
          .compactMap { $0 }
          .joined(separator: " ")
        updated.isReviewed = false
        return updated
      }

      guard let existing = matches.first else {
        var updated = candidate
        updated.existingInventoryBatchID = nil
        updated.existingQuantity = nil
        if updated.importAction == .replaceExistingQuantity {
          updated.importAction = .addSeparateBatch
        }
        return updated
      }
      var updated = candidate
      updated.existingInventoryBatchID = existing.id
      updated.existingQuantity = existing.quantity
      updated.importAction = .replaceExistingQuantity
      updated.isReviewed = false
      return updated
    }
  }
}
