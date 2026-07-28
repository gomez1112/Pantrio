import PantrioCore
import SwiftData
import SwiftUI

struct BootstrapView: View {
  @Environment(\.modelContext) private var modelContext
  @Environment(AppModel.self) private var appModel
  @Query private var households: [Household]
  @Query private var batches: [InventoryBatch]
  @AppStorage("notifications.deliveryHour") private var deliveryHour = 9
  @State private var didBootstrap = false

  var body: some View {
    Group {
      if let startupFailureMessage = appModel.startupFailureMessage {
        ContentUnavailableView {
          Label("Storage Is Unavailable", systemImage: "externaldrive.badge.exclamationmark")
        } description: {
          Text(startupFailureMessage)
        }
        .padding()
      } else {
        RootView()
      }
    }
    .task {
      guard appModel.startupFailureMessage == nil, !didBootstrap else { return }
      didBootstrap = true
      do {
        #if DEBUG
          if CommandLine.arguments.contains("-seed-sample-data") {
            try SampleDataSeeder.seed(modelContext: modelContext)
            WidgetRefreshService.reloadAll()
          } else if batches.isEmpty {
            try SampleDataSeeder.seedIfNeeded(modelContext: modelContext)
            WidgetRefreshService.reloadAll()
          }
        #else
          if CommandLine.arguments.contains("-seed-sample-data") {
            try SampleDataSeeder.seed(modelContext: modelContext)
            WidgetRefreshService.reloadAll()
          } else if households.isEmpty {
            modelContext.insert(Household())
            try modelContext.save()
            WidgetRefreshService.reloadAll()
          }
        #endif

        let descriptor = FetchDescriptor<Household>()
        if let household = try modelContext.fetch(descriptor).first,
          household.notificationsEnabled
        {
          try? await ExpirationNotificationService.shared.scheduleDailySummary(
            batches: batches.map(\.snapshot),
            reminderDays: household.defaultExpirationReminderDays,
            deliveryHour: deliveryHour
          )
        }
      } catch {
        #if DEBUG
          appModel.persistenceMessage = "Sample data could not be loaded: \(error.localizedDescription)"
        #else
          // Feature-level write errors remain recoverable and are surfaced
          // where the user attempted the action.
        #endif
      }
    }
  }
}
