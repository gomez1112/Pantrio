import SwiftUI
import WidgetKit

@main
struct PantrioWidgetBundle: WidgetBundle {
  var body: some Widget {
    ExpiringSoonWidget()
    LowStockWidget()
    ShoppingCountWidget()
    MonthlySpendingWidget()
    QuickAddWidget()
  }
}
