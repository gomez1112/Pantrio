import Observation
import PantrioCore

@MainActor
@Observable
final class NotificationSettingsModel {
  var permissionState: NotificationPermissionState = .unknown
  var isUpdating = false
  var message: String?

  private let service = ExpirationNotificationService.shared

  func refresh() async {
    permissionState = await service.permissionState()
  }

  func setEnabled(
    _ enabled: Bool,
    household: Household,
    batches: [InventoryBatch],
    deliveryHour: Int,
    save: () throws -> Void
  ) async {
    isUpdating = true
    defer { isUpdating = false }
    do {
      if enabled {
        let allowed = try await service.requestAuthorization()
        permissionState = await service.permissionState()
        guard allowed else {
          household.notificationsEnabled = false
          try save()
          message = "Notifications remain off. You can change permission in System Settings."
          return
        }
        household.notificationsEnabled = true
        try save()
        try await service.scheduleDailySummary(
          batches: batches.map(\.snapshot),
          reminderDays: household.defaultExpirationReminderDays,
          deliveryHour: deliveryHour
        )
      } else {
        household.notificationsEnabled = false
        try save()
        await service.cancelDailySummary()
      }
    } catch {
      message = error.localizedDescription
    }
  }

  func reschedule(
    household: Household,
    batches: [InventoryBatch],
    deliveryHour: Int
  ) async {
    guard household.notificationsEnabled else { return }
    do {
      try await service.scheduleDailySummary(
        batches: batches.map(\.snapshot),
        reminderDays: household.defaultExpirationReminderDays,
        deliveryHour: deliveryHour
      )
    } catch {
      message = error.localizedDescription
    }
  }
}
