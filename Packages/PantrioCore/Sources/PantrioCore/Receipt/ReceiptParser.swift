import Foundation

public struct ReceiptParser: Sendable {
  public var calendar: Calendar
  public var defaultCurrencyCode: String

  public init(calendar: Calendar = .current, defaultCurrencyCode: String = "USD") {
    self.calendar = calendar
    self.defaultCurrencyCode = defaultCurrencyCode
  }

  public func parse(lines rawLines: [OCRTextLine], now: Date = .now) throws -> ReceiptDraft {
    let lines =
      rawLines
      .map {
        OCRTextLine(
          id: $0.id, text: clean($0.text), confidence: $0.confidence, sequence: $0.sequence)
      }
      .filter { !$0.text.isEmpty }
      .sorted { $0.sequence < $1.sequence }

    guard !lines.isEmpty else { throw ReceiptParsingError.noRecognizedText }

    var metadata = ReceiptMetadata(currencyCode: defaultCurrencyCode)
    metadata.storeName = extractStoreName(from: lines)
    metadata.purchaseDate = extractDate(from: lines, now: now)

    var summaryIndexes = Set<Int>()
    for line in lines {
      let lower = line.text.lowercased()
      guard let amount = PriceParser.trailingAmount(in: line.text)?.amount else { continue }
      if containsKeyword(lower, keywords: ["subtotal", "sub total"]) {
        metadata.subtotal = amount.magnitudeValue
        summaryIndexes.insert(line.sequence)
      } else if containsKeyword(lower, keywords: ["tax", "sales tax", "vat"]) {
        metadata.tax = amount.magnitudeValue
        summaryIndexes.insert(line.sequence)
      } else if containsKeyword(lower, keywords: ["discount", "coupon", "savings", "promo"]) {
        let isSummary = containsKeyword(
          lower,
          keywords: [
            "total discount", "discount total", "total savings", "you saved", "coupon total",
          ])
        if isSummary {
          metadata.discounts += amount.magnitudeValue
          summaryIndexes.insert(line.sequence)
        }
      } else if containsTotalKeyword(lower) {
        metadata.total = amount.magnitudeValue
        summaryIndexes.insert(line.sequence)
      }
    }

    var parsedLines: [ReceiptParsedLine] = []
    var pendingDescription: OCRTextLine?
    let bodyStartSequence = itemBodyStartSequence(in: lines)
    var index = 0
    while index < lines.count {
      let line = lines[index]
      defer { index += 1 }

      if line.sequence < bodyStartSequence
        || line.text == metadata.storeName
        || summaryIndexes.contains(line.sequence)
        || isMetadataOnlyLine(line.text)
        || looksLikeAddress(line.text)
      {
        continue
      }

      if let quantityLine = parseQuantityAtPrice(line, pendingDescription: pendingDescription) {
        parsedLines.append(quantityLine)
        pendingDescription = nil
        continue
      }

      if let weighted = parseWeightedLine(line, pendingDescription: pendingDescription) {
        parsedLines.append(weighted)
        pendingDescription = nil
        continue
      }

      if let standard = parseStandardLine(line, pendingDescription: pendingDescription) {
        if standard.kind == .discount {
          metadata.discounts += standard.totalPrice.magnitudeValue
        }
        parsedLines.append(standard)
        pendingDescription = nil
        continue
      }

      if isPotentialProductDescription(line.text) {
        if let existing = pendingDescription {
          pendingDescription = OCRTextLine(
            text: "\(existing.text) \(line.text)",
            confidence: min(existing.confidence, line.confidence),
            sequence: existing.sequence
          )
        } else {
          pendingDescription = line
        }
      }
    }

    let productLines = parsedLines.filter { $0.kind != .fee }
    guard !productLines.isEmpty || metadata.total != nil else {
      throw ReceiptParsingError.noUsableContent
    }

    let positiveTotals = productLines.map(\.totalPrice).filter { $0 > .zero }
    let amounts = PurchaseRules.reconcile(
      lineTotals: positiveTotals,
      detectedSubtotal: metadata.subtotal,
      tax: metadata.tax ?? .zero,
      discounts: metadata.discounts,
      detectedTotal: metadata.total
    )
    metadata.subtotal = metadata.subtotal ?? amounts.subtotal
    metadata.tax = metadata.tax ?? .zero
    metadata.total = metadata.total ?? amounts.total

    let metadataCount = [
      metadata.storeName != nil,
      metadata.purchaseDate != nil,
      metadata.subtotal != nil,
      metadata.tax != nil,
      metadata.total != nil,
    ].filter { $0 }.count
    let overall = ConfidenceScorer.overall(lines: parsedLines, metadataFieldsFound: metadataCount)

    var warnings: [String] = []
    if metadata.storeName == nil { warnings.append("Confirm the store name.") }
    if metadata.purchaseDate == nil { warnings.append("Confirm the purchase date.") }
    if metadata.total == nil { warnings.append("Confirm the receipt total.") }
    if !PurchaseRules.isBalanced(amounts) {
      warnings.append("The detected subtotal, tax, discounts, and total do not fully reconcile.")
    }
    let lowConfidenceCount = parsedLines.filter { $0.confidenceLevel == .low }.count
    if lowConfidenceCount > 0 {
      warnings.append(
        "Review \(lowConfidenceCount) low-confidence item\(lowConfidenceCount == 1 ? "" : "s").")
    }

    return ReceiptDraft(
      metadata: metadata,
      lineItems: parsedLines,
      recognizedText: lines.map(\.text).joined(separator: "\n"),
      warnings: warnings,
      overallConfidence: overall,
      requiresReview: true
    )
  }

  public func parse(text: String, defaultConfidence: Double = 0.92, now: Date = .now) throws
    -> ReceiptDraft
  {
    let lines =
      text
      .split(whereSeparator: \.isNewline)
      .enumerated()
      .map {
        OCRTextLine(text: String($0.element), confidence: defaultConfidence, sequence: $0.offset)
      }
    return try parse(lines: lines, now: now)
  }

  private func parseQuantityAtPrice(
    _ line: OCRTextLine,
    pendingDescription: OCRTextLine?
  ) -> ReceiptParsedLine? {
    let pattern =
      #"^(?:(.+?)\s+)?([0-9OoIl|]+(?:[.,][0-9OoIl|]+)?)\s*@\s*[$€£]?\s*([0-9OoIl|]+[.,][0-9OoIl|]{2})\s+[-−]?[$€£]?\s*([0-9OoIl|]+[.,][0-9OoIl|]{2})$"#
    guard let captures = captures(pattern: pattern, text: line.text), captures.count == 4 else {
      return nil
    }
    let inlineDescription = captures[0]
    let description = [pendingDescription?.text, inlineDescription]
      .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
      .filter { !$0.isEmpty }
      .joined(separator: " ")
    guard !description.isEmpty,
      let quantity = parseFlexibleDecimal(captures[1]),
      let unitPrice = PriceParser.parseToken(captures[2]),
      let total = PriceParser.parseToken(captures[3])
    else { return nil }

    let expected = DecimalSupport.rounded(DecimalSupport.multiplied(quantity, by: unitPrice))
    let balanced = (expected - total).magnitudeValue <= (Decimal(string: "0.02") ?? .zero)
    let combinedConfidence = min(line.confidence, pendingDescription?.confidence ?? 1)
    return makeLine(
      rawText: [pendingDescription?.text, line.text].compactMap { $0 }.joined(separator: " "),
      description: description,
      quantity: quantity,
      unit: .item,
      unitPrice: unitPrice,
      total: total,
      kind: .product,
      ocrConfidence: combinedConfidence,
      sourceIndexes: [pendingDescription?.sequence, line.sequence].compactMap { $0 },
      balanced: balanced
    )
  }

  private func parseWeightedLine(
    _ line: OCRTextLine,
    pendingDescription: OCRTextLine?
  ) -> ReceiptParsedLine? {
    let pattern =
      #"^(.+?)\s+([0-9OoIl|]+(?:[.,][0-9OoIl|]+)?)\s*(lb|lbs|oz|kg|g)\s+[-−]?[$€£]?\s*([0-9OoIl|]+[.,][0-9OoIl|]{2})$"#
    guard let captures = captures(pattern: pattern, text: line.text), captures.count == 4,
      let quantity = parseFlexibleDecimal(captures[1]),
      let total = PriceParser.parseToken(captures[3])
    else { return nil }

    let inline = captures[0]
    let description = [pendingDescription?.text, inline].compactMap { $0 }.joined(separator: " ")
    let unit = unit(for: captures[2])
    let unitPrice = PurchaseRules.unitPrice(total: total, quantity: quantity)
    return makeLine(
      rawText: [pendingDescription?.text, line.text].compactMap { $0 }.joined(separator: " "),
      description: description,
      quantity: quantity,
      unit: unit,
      unitPrice: unitPrice,
      total: total,
      kind: .weightedProduct,
      ocrConfidence: min(line.confidence, pendingDescription?.confidence ?? 1),
      sourceIndexes: [pendingDescription?.sequence, line.sequence].compactMap { $0 },
      balanced: unitPrice != nil
    )
  }

  private func parseStandardLine(
    _ line: OCRTextLine,
    pendingDescription: OCRTextLine?
  ) -> ReceiptParsedLine? {
    guard let parsedAmount = PriceParser.trailingAmount(in: line.text) else { return nil }
    let inlineDescription = String(line.text[..<parsedAmount.range.lowerBound])
      .trimmingCharacters(
        in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "-:·")))
    let isPriceOnly = inlineDescription.isEmpty
    let description: String
    if let pendingDescription {
      description =
        isPriceOnly ? pendingDescription.text : "\(pendingDescription.text) \(inlineDescription)"
    } else {
      description = inlineDescription
    }
    guard !description.isEmpty else { return nil }

    let lower = description.lowercased()
    let kind: ReceiptLineKind =
      containsKeyword(lower, keywords: ["coupon", "discount", "savings", "promo"])
        || parsedAmount.amount < .zero ? .discount : .product
    let total = kind == .discount ? -parsedAmount.amount.magnitudeValue : parsedAmount.amount
    return makeLine(
      rawText: [pendingDescription?.text, line.text].compactMap { $0 }.joined(separator: " "),
      description: description,
      quantity: 1,
      unit: .item,
      unitPrice: total,
      total: total,
      kind: kind,
      ocrConfidence: min(line.confidence, pendingDescription?.confidence ?? 1),
      sourceIndexes: [pendingDescription?.sequence, line.sequence].compactMap { $0 },
      balanced: true
    )
  }

  private func makeLine(
    rawText: String,
    description: String,
    quantity: Decimal,
    unit: InventoryUnit,
    unitPrice: Decimal?,
    total: Decimal,
    kind: ReceiptLineKind,
    ocrConfidence: Double,
    sourceIndexes: [Int],
    balanced: Bool
  ) -> ReceiptParsedLine {
    let requiredRepair = rawText.contains(where: { "OoIl|".contains($0) })
    let score = ConfidenceScorer.score(
      ocrConfidence: ocrConfidence,
      hasDescription: !description.isEmpty,
      hasPrice: true,
      hasQuantity: quantity > .zero,
      requiredOCRRepair: requiredRepair,
      isBalancedAgainstUnitPrice: balanced
    )
    let level = ConfidenceScorer.level(for: score)
    return ReceiptParsedLine(
      rawText: rawText,
      rawDescription: description,
      normalizedName: normalizeProductName(description),
      quantity: quantity,
      unit: unit,
      unitPrice: unitPrice,
      totalPrice: total,
      category: inferCategory(from: description),
      kind: kind,
      confidenceScore: score,
      confidenceLevel: level,
      sourceLineIndexes: sourceIndexes,
      requiresReview: level != .high || kind != .product
    )
  }

  private func itemBodyStartSequence(in lines: [OCRTextLine]) -> Int {
    if let datedLine = lines.first(where: { extractDate(from: [$0], now: .now) != nil }) {
      return datedLine.sequence + 1
    }
    if let firstPricedLine = lines.first(where: { line in
      PriceParser.trailingAmount(in: line.text) != nil
        && !containsKeyword(
          line.text.lowercased(), keywords: ["subtotal", "tax", "total", "coupon", "discount"])
    }) {
      return firstPricedLine.sequence
    }
    return lines.first?.sequence ?? 0
  }

  private func looksLikeAddress(_ text: String) -> Bool {
    let lower = text.lowercased()
    let streetWords = [
      "street", " st", "road", " rd", "avenue", " ave", "boulevard", " blvd", "drive", " dr",
      "lane", " ln",
    ]
    let hasPostalCode = text.range(of: #"\b\d{5}(?:-\d{4})?\b"#, options: .regularExpression) != nil
    let beginsWithNumber = text.range(of: #"^\d{1,6}\s+"#, options: .regularExpression) != nil
    return hasPostalCode || (beginsWithNumber && streetWords.contains(where: lower.contains))
  }

  private func extractStoreName(from lines: [OCRTextLine]) -> String? {
    lines.prefix(6).first { line in
      let lower = line.text.lowercased()
      return !line.text.isEmpty
        && PriceParser.amounts(in: line.text).isEmpty
        && extractDate(from: [line], now: .now) == nil
        && !containsKeyword(
          lower,
          keywords: [
            "receipt", "cashier", "register", "transaction", "tel", "phone", "www", "thank",
          ])
        && line.text.filter(\.isLetter).count >= 3
    }?.text
  }

  private func extractDate(from lines: [OCRTextLine], now: Date) -> Date? {
    let patterns = [
      #"\b(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})\b"#,
      #"\b(\d{4})[/-](\d{1,2})[/-](\d{1,2})\b"#,
    ]
    for line in lines {
      for (patternIndex, pattern) in patterns.enumerated() {
        guard let values = captures(pattern: pattern, text: line.text), values.count == 3 else {
          continue
        }
        let components: DateComponents
        if patternIndex == 0 {
          let yearValue = Int(values[2]) ?? calendar.component(.year, from: now)
          let fullYear = yearValue < 100 ? 2000 + yearValue : yearValue
          components = DateComponents(year: fullYear, month: Int(values[0]), day: Int(values[1]))
        } else {
          components = DateComponents(
            year: Int(values[0]), month: Int(values[1]), day: Int(values[2]))
        }
        if let date = calendar.date(from: components) { return date }
      }
    }
    return nil
  }

  private func captures(pattern: String, text: String) -> [String]? {
    guard let expression = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
    else { return nil }
    let fullRange = NSRange(text.startIndex..<text.endIndex, in: text)
    guard let match = expression.firstMatch(in: text, range: fullRange) else { return nil }
    return (1..<match.numberOfRanges).map { index in
      guard match.range(at: index).location != NSNotFound,
        let range = Range(match.range(at: index), in: text)
      else { return "" }
      return String(text[range])
    }
  }

  private func parseFlexibleDecimal(_ value: String) -> Decimal? {
    let repaired = PriceParser.repairOCRDigits(in: value).replacingOccurrences(of: ",", with: ".")
    return Decimal(string: repaired, locale: Locale(identifier: "en_US_POSIX"))
  }

  private func clean(_ text: String) -> String {
    text
      .replacingOccurrences(of: "\u{00A0}", with: " ")
      .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
      .trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private func containsKeyword(_ text: String, keywords: [String]) -> Bool {
    keywords.contains { text.contains($0) }
  }

  private func containsTotalKeyword(_ text: String) -> Bool {
    containsKeyword(text, keywords: ["grand total", "amount due", "balance due", "total"])
      && !containsKeyword(text, keywords: ["subtotal", "sub total"])
  }

  private func isMetadataOnlyLine(_ text: String) -> Bool {
    let lower = text.lowercased()
    if extractDate(from: [OCRTextLine(text: text, sequence: 0)], now: .now) != nil { return true }
    return containsKeyword(
      lower,
      keywords: [
        "receipt", "cashier", "register", "transaction", "payment", "visa", "mastercard",
        "change", "tender", "thank you", "www.", "http", "phone", "tel:", "member",
      ])
  }

  private func isPotentialProductDescription(_ text: String) -> Bool {
    guard PriceParser.amounts(in: text).isEmpty else { return false }
    let letterCount = text.filter(\.isLetter).count
    return letterCount >= 3 && text.count <= 80
  }

  private func unit(for token: String) -> InventoryUnit {
    switch token.lowercased() {
    case "lb", "lbs": .pound
    case "oz": .ounce
    case "kg": .kilogram
    case "g": .gram
    default: .item
    }
  }

  private func normalizeProductName(_ value: String) -> String {
    let cleaned =
      value
      .replacingOccurrences(
        of: #"\b(SKU|ITEM)\s*#?\d+\b"#, with: "", options: [.regularExpression, .caseInsensitive]
      )
      .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    return cleaned.isEmpty ? value.capitalized : cleaned.lowercased().capitalized
  }

  private func inferCategory(from value: String) -> FoodCategory {
    let lower = value.lowercased()
    let mappings: [(FoodCategory, [String])] = [
      (
        .produce,
        [
          "banana", "apple", "orange", "lettuce", "tomato", "avocado", "onion", "potato", "berry",
          "grape", "fruit", "vegetable",
        ]
      ),
      (.dairy, ["milk", "cheese", "yogurt", "cream", "butter", "egg"]),
      (.meat, ["chicken", "beef", "pork", "turkey", "steak", "sausage"]),
      (.seafood, ["salmon", "shrimp", "fish", "tuna", "cod"]),
      (.bakery, ["bread", "bagel", "roll", "muffin", "cake", "tortilla"]),
      (.frozen, ["frozen", "ice cream"]),
      (.beverages, ["juice", "water", "soda", "coffee", "tea"]),
      (.snacks, ["chips", "cookie", "cracker", "snack", "popcorn"]),
      (.condiments, ["sauce", "ketchup", "mustard", "mayo", "dressing"]),
      (.grains, ["rice", "pasta", "cereal", "oat", "flour"]),
      (.cannedGoods, ["canned", "beans", "soup"]),
    ]
    return mappings.first(where: { mapping in mapping.1.contains(where: lower.contains) })?.0
      ?? .other
  }
}
