import Foundation
import Testing

@testable import PantrioCore

@Suite("Inventory quantity rules")
struct InventoryRulesTests {
  @Test("Removing part of a batch retains an active status")
  func partialRemoval() throws {
    let result = try InventoryRules.remove(
      amount: decimal("1.5"),
      from: decimal("3"),
      lowStockThreshold: 1,
      terminalStatus: .consumed
    )
    #expect(result.newQuantity == decimal("1.5"))
    #expect(result.resultingStatus == .available)
  }

  @Test("Crossing the threshold produces low stock")
  func lowStock() throws {
    let result = try InventoryRules.adjustedQuantity(
      current: 3,
      by: -2,
      lowStockThreshold: 1
    )
    #expect(result.newQuantity == 1)
    #expect(result.resultingStatus == .low)
  }

  @Test("Removing the final quantity uses the requested terminal status")
  func completeRemoval() throws {
    let result = try InventoryRules.remove(
      amount: 2,
      from: 2,
      lowStockThreshold: 1,
      terminalStatus: .discarded
    )
    #expect(result.newQuantity == .zero)
    #expect(result.resultingStatus == .discarded)
  }

  @Test("A batch can never become negative")
  func preventsNegativeQuantity() {
    #expect(throws: InventoryMutationError.self) {
      _ = try InventoryRules.remove(
        amount: 3, from: 2, lowStockThreshold: nil, terminalStatus: .consumed)
    }
  }

  @Test("Remaining value is proportional to remaining quantity")
  func remainingValue() {
    let value = InventoryRules.estimatedRemainingValue(
      originalQuantity: 4,
      remainingQuantity: 1,
      totalPrice: decimal("10.00")
    )
    #expect(value == decimal("2.50"))
  }
}
