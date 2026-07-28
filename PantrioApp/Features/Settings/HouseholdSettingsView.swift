import PantrioCore
import SwiftData
import SwiftUI

struct HouseholdSettingsView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(StoreManager.self) private var storeManager
  @Query private var households: [Household]
  @State private var newMemberName = ""
  @State private var showPaywall = false

  private let commonCurrencies = ["USD", "CAD", "EUR", "GBP", "DOP", "MXN", "JPY", "AUD"]

  var body: some View {
    Form {
      if let household = households.first {
        @Bindable var household = household

        Section("Household") {
          TextField("Name", text: $household.name)
            .onSubmit { save() }
          Picker("Currency", selection: $household.defaultCurrencyCode) {
            ForEach(commonCurrencies, id: \.self) { code in
              Text(currencyName(code)).tag(code)
            }
          }
          Picker("Default storage", selection: $household.defaultStorageLocationRawValue) {
            ForEach(StorageLocation.allCases) { location in
              Label(location.displayName, systemImage: location.symbolName)
                .tag(location.rawValue)
            }
          }
        }

        Section {
          Toggle(
            "Suggest low-stock items automatically",
            isOn: automaticShoppingSuggestionsBinding(for: household)
          )
          Picker("Receipt retention", selection: $household.receiptRetentionRawValue) {
            Text("Structured data only").tag(ReceiptRetentionPreference.structuredDataOnly.rawValue)
            Text("Keep original receipt").tag(ReceiptRetentionPreference.retainOriginal.rawValue)
          }
        } header: {
          Text("Defaults")
        } footer: {
          Text(
            "Keeping an original receipt stores it with the purchase and may sync it through your private iCloud database."
          )
        }

        Section {
          ForEach(household.memberDisplayNames, id: \.self) { member in
            Text(member)
          }
          .onDelete { offsets in
            household.memberDisplayNames.remove(atOffsets: offsets)
            save()
          }

          HStack {
            TextField("Member display name", text: $newMemberName)
            Button("Add") {
              let name = newMemberName.trimmingCharacters(in: .whitespacesAndNewlines)
              guard !name.isEmpty else { return }
              household.memberDisplayNames.append(name)
              newMemberName = ""
              save()
            }
            .disabled(newMemberName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
          }
        } header: {
          Text("Members")
        } footer: {
          Text(
            "Member names are household metadata. True multi-user CloudKit sharing must be configured and tested with your production CloudKit container before it is offered to customers."
          )
        }

        Section("Sharing") {
          if storeManager.tier == .pro {
            LabeledContent(
              "CloudKit sharing",
              value: household.cloudKitShareRecordName == nil ? "Not configured" : "Configured")
            Text(
              "The project includes stable sharing metadata and a documented CKShare integration point. It does not pretend that a local toggle shares data with another Apple Account."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
          } else {
            Button {
              showPaywall = true
            } label: {
              Label("Household sharing is a Pro feature", systemImage: "person.2")
            }
          }
        }
      }
    }
    .formStyle(.grouped)
    .navigationTitle("Household")
    .onDisappear { save() }
    .sheet(isPresented: $showPaywall) {
      NavigationStack { PaywallView() }
        .environment(storeManager)
    }
  }

  private func automaticShoppingSuggestionsBinding(for household: Household) -> Binding<Bool> {
    Binding<Bool>(
      get: { household.automaticShoppingSuggestionsEnabled },
      set: { enabled in
        guard storeManager.tier == .pro || !enabled else {
          showPaywall = true
          return
        }
        household.automaticShoppingSuggestionsEnabled = enabled
        save()
      }
    )
  }

  private func save() {
    try? modelContext.save()
  }

  private func currencyName(_ code: String) -> String {
    let name = Locale.current.localizedString(forCurrencyCode: code) ?? code
    return "\(name) (\(code))"
  }
}
