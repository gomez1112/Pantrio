import PantrioCore
import WidgetKit

struct PantrioWidgetEntry: TimelineEntry {
  let date: Date
  let snapshot: PantrioWidgetSnapshot
}

struct PantrioWidgetProvider: TimelineProvider {
  func placeholder(in context: Context) -> PantrioWidgetEntry {
    PantrioWidgetEntry(date: .now, snapshot: .placeholder)
  }

  func getSnapshot(
    in context: Context, completion: @escaping @Sendable (PantrioWidgetEntry) -> Void
  ) {
    let isPreview = context.isPreview

    Task {
      let snapshot =
        isPreview
        ? PantrioWidgetSnapshot.placeholder
        : await WidgetDataProvider.shared.snapshot()
      completion(PantrioWidgetEntry(date: .now, snapshot: snapshot))
    }
  }

  func getTimeline(
    in context: Context, completion: @escaping @Sendable (Timeline<PantrioWidgetEntry>) -> Void
  ) {
    Task {
      let now = Date.now
      let snapshot = await WidgetDataProvider.shared.snapshot(at: now)
      let entry = PantrioWidgetEntry(date: now, snapshot: snapshot)
      let nextRefresh =
        Calendar.current.date(byAdding: .hour, value: 2, to: now) ?? now.addingTimeInterval(7_200)
      completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
  }
}
