import Foundation

public enum InventoryMutationError: Error, Equatable, Sendable {
  case amountMustBePositive
  case insufficientQuantity(available: Decimal, requested: Decimal)
  case inactiveBatch
}

public struct InventoryAdjustment: Equatable, Sendable {
  public let previousQuantity: Decimal
  public let newQuantity: Decimal
  public let eventQuantity: Decimal
  public let resultingStatus: InventoryStatus

  public init(
    previousQuantity: Decimal,
    newQuantity: Decimal,
    eventQuantity: Decimal,
    resultingStatus: InventoryStatus
  ) {
    self.previousQuantity = previousQuantity
    self.newQuantity = newQuantity
    self.eventQuantity = eventQuantity
    self.resultingStatus = resultingStatus
  }
}

public enum InventoryRules {
  public static func adjustedQuantity(
    current: Decimal,
    by delta: Decimal,
    lowStockThreshold: Decimal?
  ) throws -> InventoryAdjustment {
    let updated = current + delta
    guard updated >= .zero else {
      throw InventoryMutationError.insufficientQuantity(available: current, requested: -delta)
    }
    return InventoryAdjustment(
      previousQuantity: current,
      newQuantity: updated,
      eventQuantity: delta.magnitudeValue,
      resultingStatus: status(for: updated, lowStockThreshold: lowStockThreshold)
    )
  }

  public static func observedQuantity(
    current: Decimal,
    observed: Decimal,
    lowStockThreshold: Decimal?
  ) throws -> InventoryAdjustment {
    guard observed > .zero else { throw InventoryMutationError.amountMustBePositive }
    return InventoryAdjustment(
      previousQuantity: current,
      newQuantity: observed,
      eventQuantity: (observed - current).magnitudeValue,
      resultingStatus: status(for: observed, lowStockThreshold: lowStockThreshold)
    )
  }

  public static func remove(
    amount: Decimal,
    from current: Decimal,
    lowStockThreshold: Decimal?,
    terminalStatus: InventoryStatus
  ) throws -> InventoryAdjustment {
    guard amount > .zero else { throw InventoryMutationError.amountMustBePositive }
    guard current >= amount else {
      throw InventoryMutationError.insufficientQuantity(available: current, requested: amount)
    }
    let updated = current - amount
    let status: InventoryStatus
    if updated == .zero {
      status = terminalStatus
    } else {
      status = self.status(for: updated, lowStockThreshold: lowStockThreshold)
    }
    return InventoryAdjustment(
      previousQuantity: current,
      newQuantity: updated,
      eventQuantity: amount,
      resultingStatus: status
    )
  }

  public static func status(
    for quantity: Decimal,
    lowStockThreshold: Decimal?
  ) -> InventoryStatus {
    guard quantity > .zero else { return .consumed }
    guard let threshold = lowStockThreshold, threshold > .zero else { return .available }
    return quantity <= threshold ? .low : .available
  }

  public static func isLowStock(quantity: Decimal, threshold: Decimal?) -> Bool {
    guard quantity > .zero, let threshold, threshold > .zero else { return false }
    return quantity <= threshold
  }

  public static func estimatedRemainingValue(
    originalQuantity: Decimal,
    remainingQuantity: Decimal,
    totalPrice: Decimal?
  ) -> Decimal? {
    guard originalQuantity > .zero, remainingQuantity >= .zero, let totalPrice else { return nil }
    guard let ratio = DecimalSupport.divided(remainingQuantity, by: originalQuantity) else {
      return nil
    }
    return DecimalSupport.rounded(DecimalSupport.multiplied(totalPrice, by: ratio))
  }
}
