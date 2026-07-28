import Foundation
import Testing

@testable import PantrioCore

@Suite("Expiration organization")
struct ExpirationRulesTests {
  @Test("Past dates are organizational and do not mutate inventory status")
  func pastDateBucket() {
    let now = date(2026, 7, 27)
    let item = batch(expirationDate: date(2026, 7, 26), status: .available)
    let result = ExpirationRules.group([item], now: now, useSoonDays: 3, calendar: utcCalendar())
    #expect(result.pastSavedDate.map(\.id) == [item.id])
    #expect(item.status == .available)
  }

  @Test("A date exactly at the reminder boundary is use soon")
  func boundaryDate() {
    let now = date(2026, 7, 27)
    let value = ExpirationRules.bucket(
      for: date(2026, 7, 30),
      now: now,
      useSoonDays: 3,
      calendar: utcCalendar()
    )
    #expect(value == .useSoon)
  }

  @Test("Start-of-day comparison survives a daylight-saving transition")
  func daylightSavingBoundary() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
    let now =
      calendar.date(from: DateComponents(year: 2026, month: 3, day: 8, hour: 23, minute: 30))
      ?? .distantPast
    let nextDay =
      calendar.date(from: DateComponents(year: 2026, month: 3, day: 9, hour: 1)) ?? .distantPast
    #expect(
      ExpirationRules.bucket(for: nextDay, now: now, useSoonDays: 1, calendar: calendar) == .useSoon
    )
  }

  @Test("Missing dates are grouped separately")
  func missingDate() {
    #expect(
      ExpirationRules.bucket(for: nil, now: .now, useSoonDays: 3, calendar: .current)
        == .missingDate)
  }
}
