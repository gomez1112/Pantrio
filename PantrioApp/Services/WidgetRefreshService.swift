import WidgetKit

@MainActor
enum WidgetRefreshService {
  static func reloadAll() {
    WidgetCenter.shared.reloadAllTimelines()
  }
}
