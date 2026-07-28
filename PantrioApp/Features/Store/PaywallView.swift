import PantrioCore
import StoreKit
import SwiftUI

struct PaywallView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL
  @Environment(StoreManager.self) private var storeManager
  @State private var completedPurchase = false

  var body: some View {
    PantrioPage(maxWidth: 760, spacing: 28) {
      header
      featureGrid
      purchaseOptions
      trustText
    }
    .navigationTitle("Pantrio Pro")
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Close") { dismiss() }
      }
    }
    .task {
      if storeManager.loadState == .idle {
        await storeManager.start()
      }
    }
    .alert("Pantrio Pro", isPresented: messageBinding) {
      Button("OK") {
        storeManager.purchaseMessage = nil
        if completedPurchase { dismiss() }
      }
    } message: {
      Text(storeManager.purchaseMessage ?? "")
    }
  }

  private var header: some View {
    PantrioHeroHeader(
      title: storeManager.tier == .pro
        ? "Pantrio Pro Is Active" : "Do more with the groceries you already track",
      subtitle: "Unlimited inventory and receipt review, complete spending history, export, advanced insights, widgets, and Mac power tools.",
      systemImage: "shippingbox.and.arrow.backward.fill",
      tint: PantrioPalette.accent
    )
  }

  private var featureGrid: some View {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 14)], spacing: 14) {
      feature("Unlimited inventory", "shippingbox", "Keep every active batch without a cap.")
      feature(
        "Unlimited receipt review", "doc.text.viewfinder",
        "Process and confirm as many receipts as needed.")
      feature(
        "Complete insights", "chart.xyaxis.line",
        "See category, store, waste, and consumption trends.")
      feature(
        "Export and history", "square.and.arrow.up",
        "Retain complete purchase history and export your data.")
      feature(
        "Advanced widgets", "rectangle.3.group", "Keep important household signals close at hand.")
      feature("Mac power tools", "macbook", "Use tables, selection, commands, and batch editing.")
    }
  }

  @ViewBuilder
  private var purchaseOptions: some View {
    if storeManager.tier == .pro {
      Label("Purchased with your Apple Account", systemImage: "checkmark.seal.fill")
        .font(.title3.bold())
        .foregroundStyle(.green)
    } else {
      VStack(spacing: 12) {
        switch storeManager.loadState {
        case .idle, .loading:
          ProgressView("Loading purchase options…")
        case .failed(let message):
          ContentUnavailableView {
            Label("Purchase Options Unavailable", systemImage: "exclamationmark.triangle")
          } description: {
            Text(message)
          } actions: {
            Button("Try Again") { Task { await storeManager.reloadProducts() } }
          }
        case .ready:
          ForEach(storeManager.products) { product in
            purchaseButton(product)
          }
          if storeManager.products.isEmpty {
            Text(
              "No StoreKit products were returned. Confirm the StoreKit configuration or App Store Connect identifiers."
            )
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
          }
        }

        Button {
          Task { await storeManager.restorePurchases() }
        } label: {
          if storeManager.isRestoring {
            ProgressView()
          } else {
            Text("Restore Purchases")
          }
        }
        .disabled(storeManager.isRestoring || storeManager.isPurchasing)

        Button("Manage Subscription") {
          guard let url = URL(string: "https://apps.apple.com/account/subscriptions") else {
            return
          }
          openURL(url)
        }
        .font(.footnote)
      }
      .frame(maxWidth: 520)
    }
  }

  private func purchaseButton(_ product: Product) -> some View {
    Button {
      Task {
        completedPurchase = await storeManager.purchase(product)
      }
    } label: {
      HStack {
        VStack(alignment: .leading, spacing: 3) {
          Text(product.displayName)
            .font(.headline)
          Text(productDescription(product))
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        Spacer()
        if storeManager.isPurchasing {
          ProgressView()
        } else {
          Text(product.displayPrice)
            .font(.headline)
        }
      }
      .padding(.vertical, 6)
    }
    .buttonStyle(.borderedProminent)
    .disabled(storeManager.isPurchasing || storeManager.isRestoring)
    .accessibilityHint("Purchases through your Apple Account")
  }

  private var trustText: some View {
    VStack(spacing: 8) {
      Text(
        "No countdowns, artificial scarcity, or preselected purchase. Annual subscriptions renew unless canceled through your Apple Account. The lifetime option is a one-time purchase."
      )
      Text(
        "Your grocery and receipt data are not sent to an external service as part of Pantrio Pro.")
    }
    .font(.footnote)
    .foregroundStyle(.secondary)
    .multilineTextAlignment(.center)
  }

  private func feature(_ title: String, _ symbol: String, _ description: String) -> some View {
    HStack(alignment: .top, spacing: 12) {
      PantrioIconTile(systemImage: symbol, tint: PantrioPalette.accent, size: 38, iconScale: 0.46)
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        Text(description)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer()
    }
    .padding()
    .pantrioCard(cornerRadius: 16, tint: PantrioPalette.accent)
    .accessibilityElement(children: .combine)
  }

  private func productDescription(_ product: Product) -> String {
    if product.id == AppConstants.annualProductIdentifier {
      return "Annual subscription. Cancel anytime in Apple Account settings."
    }
    return "One-time lifetime purchase."
  }

  private var messageBinding: Binding<Bool> {
    Binding {
      storeManager.purchaseMessage != nil
    } set: { isPresented in
      if !isPresented { storeManager.purchaseMessage = nil }
    }
  }
}

#if DEBUG
  #Preview {
    NavigationStack { PaywallView() }
      .environment(StoreManager.preview)
  }
#endif
