import Foundation
import PantrioCore
import UserNotifications

enum NotificationPermissionState: String, Sendable {
  case notDetermined
  case denied
  case authorized
  case provisional
  case ephemeral
  case unknown

  var displayName: String {
    switch self {
    case .notDetermined: "Not requested"
    case .denied: "Off in System Settings"
    case .authorized: "Allowed"
    case .provisional: "Quietly allowed"
    case .ephemeral: "Temporarily allowed"
    case .unknown: "Unknown"
    }
  }
}

actor ExpirationNotificationService {
  static let shared = ExpirationNotificationService()

  private let center = UNUserNotificationCenter.current()

  func permissionState() async -> NotificationPermissionState {
    let settings = await center.notificationSettings()
    switch settings.authorizationStatus {
    case UNAuthorizationStatus.notDetermined: return .notDetermined
    case UNAuthorizationStatus.denied: return .denied
    case UNAuthorizationStatus.authorized: return .authorized
    case UNAuthorizationStatus.provisional: return .provisional
    case UNAuthorizationStatus.ephemeral: return .ephemeral
    @unknown default: return .unknown
    }
  }

  func requestAuthorization() async throws -> Bool {
    try await center.requestAuthorization(options: [.alert, .sound, .badge])
  }

  func scheduleDailySummary(
    batches: [InventoryBatchSnapshot],
    reminderDays: Int,
    deliveryHour: Int,
    now: Date = .now,
    calendar: Calendar = .current
  ) async throws {
    center.removePendingNotificationRequests(withIdentifiers: [
      AppConstants.expirationNotificationIdentifier
    ])
    guard
      let plan = NotificationPlanner.dailySummary(
        batches: batches,
        now: now,
        reminderDays: reminderDays,
        deliveryHour: deliveryHour,
        calendar: calendar
      )
    else { return }

    let content = UNMutableNotificationContent()
    content.title = plan.title
    content.body = plan.body
    content.sound = .default
    content.threadIdentifier = "pantrio.saved-dates"
    content.interruptionLevel = .passive
    content.userInfo = ["batchIDs": plan.batchIDs.map(\.uuidString)]

    let components = calendar.dateComponents(
      [.calendar, .timeZone, .year, .month, .day, .hour, .minute],
      from: plan.deliveryDate
    )
    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    let request = UNNotificationRequest(
      identifier: AppConstants.expirationNotificationIdentifier,
      content: content,
      trigger: trigger
    )
    try await center.add(request)
  }

  func cancelDailySummary() {
    center.removePendingNotificationRequests(withIdentifiers: [
      AppConstants.expirationNotificationIdentifier
    ])
  }
}
