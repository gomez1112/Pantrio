import PantrioCore
import SwiftUI

struct FoodSymbolView: View {
  let category: FoodCategory
  var size: CGFloat = 42

  var body: some View {
    PantrioIconTile(systemImage: category.symbolName, tint: category.pantrioTint, size: size, iconScale: 0.44)
  }
}

extension FoodCategory {
  var pantrioTint: Color {
    switch self {
    case .produce: .green
    case .dairy: .cyan
    case .meat: .red
    case .seafood: .blue
    case .bakery: .orange
    case .grains: .brown
    case .cannedGoods: .teal
    case .frozen: .indigo
    case .snacks: .purple
    case .beverages: .mint
    case .condiments: .yellow
    case .spices: .green
    case .household: .gray
    case .other: .secondary
    }
  }
}
