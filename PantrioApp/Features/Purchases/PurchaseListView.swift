import PantrioCore
import SwiftData
import SwiftUI

struct PurchaseListView: View {
  @Query(sort: \Purchase.purchaseDate, order: .reverse) private var purchases: [Purchase]
  @State private var searchText = ""

  private var filtered: [Purchase] {
    guard !searchText.isEmpty else { return purchases }
    return purchases.filter { purchase in
      purchase.storeName.localizedCaseInsensitiveContains(searchText)
        || purchase.lineItems.contains {
          $0.normalizedItemName.localizedCaseInsensitiveContains(searchText)
        }
        || (purchase.recognizedReceiptText?.localizedCaseInsensitiveContains(searchText) ?? false)
    }
  }

  var body: some View {
    Group {
      if purchases.isEmpty {
        EmptyFeatureView(
          title: "No Purchase History",
          message:
            "Purchases created from manual entry, shopping, and reviewed receipts appear here.",
          systemImage: "receipt"
        )
      } else {
        List {
          Section {
            PantrioHeroHeader(
              title: "Receipt Ledger",
              subtitle: "Imported receipts and shopping checkouts become searchable purchase history.",
              systemImage: "receipt",
              tint: PantrioPalette.ocean
            )
          }
          .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
          .listRowBackground(Color.clear)

          ForEach(filtered) { purchase in
            NavigationLink {
              PurchaseDetailView(purchase: purchase)
            } label: {
              HStack(spacing: 12) {
                PantrioIconTile(systemImage: "receipt", tint: PantrioPalette.ocean, size: 38, iconScale: 0.46)
                VStack(alignment: .leading, spacing: 4) {
                  Text(purchase.store?.name ?? purchase.storeName.nilIfBlank ?? "Grocery Purchase")
                    .font(.headline)
                  Text(purchase.purchaseDate, format: .dateTime.month(.abbreviated).day().year())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                  Text(
                    "\(purchase.lineItems.count.formatted()) line item\(purchase.lineItems.count == 1 ? "" : "s")"
                  )
                  .font(.caption)
                  .foregroundStyle(.secondary)
                }
                Spacer()
                Text(purchase.total.formattedCurrency(code: purchase.currencyCode))
                  .font(.headline)
                  .monospacedDigit()
              }
              .accessibilityElement(children: .combine)
            }
          }
        }
        .scrollContentBackground(.hidden)
        .pantrioScrollBottomClearance()
        .pantrioPageBackground()
      }
    }
    .navigationTitle("Purchase History")
    .searchable(text: $searchText, prompt: "Store, item, or receipt text")
  }
}

#if DEBUG
  #Preview {
    NavigationStack { PurchaseListView() }
      .pantrioPreviewEnvironment()
  }
#endif
