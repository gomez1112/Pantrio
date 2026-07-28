import PantrioCore
import SwiftData
import SwiftUI

struct NotificationSettingsView: View {
  @Environment(\.modelContext) private var modelContext
  @Query private var households: [Household]
  @Query private var batches: [InventoryBatch]
  @AppStorage("notifications.deliveryHour") private var deliveryHour = 9
  @State private var model = NotificationSettingsModel()

  var body: some View {
    Form {
      if let household = households.first {
        Section {
          Toggle(
            "Daily saved-date summary",
            isOn: Binding(
              get: { household.notificationsEnabled },
              set: { enabled in
                Task {
                  await model.setEnabled(
                    enabled,
                    household: household,
                    batches: batches,
                    deliveryHour: deliveryHour,
                    save: { try modelContext.save() }
                  )
                }
              }
            )
          )
          .disabled(model.isUpdating)

          Picker(
            "Reminder timing",
            selection: Binding(
              get: { household.defaultExpirationReminderDays },
              set: { value in
                household.defaultExpirationReminderDays = value
                try? modelContext.save()
                Task {
                  await model.reschedule(
                    household: household, batches: batches, deliveryHour: deliveryHour)
                }
              }
            )
          ) {
            Text("Same day").tag(0)
            Text("1 day before").tag(1)
            Text("3 days before").tag(3)
            Text("5 days before").tag(5)
            Text("7 days before").tag(7)
          }

          Picker("Summary time", selection: $deliveryHour) {
            ForEach(6..<21, id: \.self) { hour in
              Text(
                DateComponents(calendar: .current, hour: hour).date?.formatted(
                  date: .omitted, time: .shortened) ?? "\(hour):00"
              )
              .tag(hour)
            }
          }
          .onChange(of: deliveryHour) {
            Task {
              await model.reschedule(
                household: household, batches: batches, deliveryHour: deliveryHour)
            }
          }

          LabeledContent("System permission", value: model.permissionState.displayName)
        } footer: {
          Text(
            "Pantrio sends one calm daily summary when several items need review. A passed saved date never automatically marks food as spoiled or unsafe."
          )
        }
      }
    }
    .formStyle(.grouped)
    .navigationTitle("Notifications")
    .task { await model.refresh() }
    .alert("Notification Settings", isPresented: messageBinding) {
      Button("OK", role: .cancel) { model.message = nil }
    } message: {
      Text(model.message ?? "")
    }
  }

  private var messageBinding: Binding<Bool> {
    Binding {
      model.message != nil
    } set: { presented in
      if !presented { model.message = nil }
    }
  }
}
