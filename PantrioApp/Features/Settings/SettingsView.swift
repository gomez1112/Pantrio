import PantrioCore
import SwiftUI

struct SettingsView: View {
  @Environment(AppModel.self) private var appModel
  @Environment(StoreManager.self) private var storeManager
  @State private var showPaywall = false

  var body: some View {
    Form {
      Section {
        VStack(alignment: .leading, spacing: 6) {
          Text("Settings")
            .font(.largeTitle.weight(.bold))
          Text("Household defaults, sync, privacy, and subscription controls.")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
      }
      .listRowBackground(Color.clear)

      Section("Household") {
        NavigationLink {
          HouseholdSettingsView()
        } label: {
          Label("Household & Defaults", systemImage: "house")
        }
        NavigationLink {
          NotificationSettingsView()
        } label: {
          Label("Notifications", systemImage: "bell")
        }
      }

      Section("Data") {
        NavigationLink {
          DataManagementView()
        } label: {
          Label("Export, Import & Backup", systemImage: "externaldrive.badge.icloud")
        }
        LabeledContent("Storage mode", value: persistenceModeName)
        if appModel.persistenceMode == .localFallback {
          Text(
            "CloudKit could not initialize, so Pantrio is using its local App Group store. Your data remains available on this device."
          )
          .font(.caption)
          .foregroundStyle(.orange)
        }
      }

      Section("Pantrio Pro") {
        LabeledContent("Status", value: storeManager.tier == .pro ? "Active" : "Free")
        Button(storeManager.tier == .pro ? "View Pantrio Pro" : "Upgrade to Pantrio Pro") {
          showPaywall = true
        }
        .buttonStyle(.borderedProminent)
        Button {
          Task { await storeManager.restorePurchases() }
        } label: {
          if storeManager.isRestoring {
            ProgressView()
          } else {
            Text("Restore Purchases")
          }
        }
        .disabled(storeManager.isRestoring)
      }

      Section("Information") {
        NavigationLink {
          PrivacyView()
        } label: {
          Label("Privacy", systemImage: "hand.raised")
        }
        NavigationLink {
          AboutView()
        } label: {
          Label("About & Support", systemImage: "info.circle")
        }
      }
    }
    .formStyle(.grouped)
    .scrollContentBackground(.hidden)
    .pantrioScrollBottomClearance()
    .pantrioPageBackground()
    .navigationTitle("Settings")
    .sheet(isPresented: $showPaywall) {
      NavigationStack { PaywallView() }
        .environment(storeManager)
    }
    .sheet(
      isPresented: Binding(
        get: { appModel.shouldShowPrivacyNotice },
        set: { appModel.shouldShowPrivacyNotice = $0 }
      )
    ) {
      NavigationStack { PrivacyView() }
    }
    .alert("Purchase Status", isPresented: purchaseMessageBinding) {
      Button("OK", role: .cancel) { storeManager.purchaseMessage = nil }
    } message: {
      Text(storeManager.purchaseMessage ?? "")
    }
  }

  private var persistenceModeName: String {
    switch appModel.persistenceMode {
    case .cloudKit: "iCloud Sync"
    case .localFallback: "Local Fallback"
    case .inMemory: "Preview Memory"
    }
  }

  private var purchaseMessageBinding: Binding<Bool> {
    Binding {
      storeManager.purchaseMessage != nil
    } set: { presented in
      if !presented { storeManager.purchaseMessage = nil }
    }
  }
}

#if DEBUG
  #Preview {
    NavigationStack { SettingsView() }
      .pantrioPreviewEnvironment()
  }
#endif
