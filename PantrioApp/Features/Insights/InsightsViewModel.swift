import Foundation
import Observation
import PantrioCore

@MainActor
@Observable
final class InsightsViewModel {
  var spendingInterval: SpendingInterval = .month
  var selectedSpendingDate: Date?
  var selectedWasteDate: Date?
}
