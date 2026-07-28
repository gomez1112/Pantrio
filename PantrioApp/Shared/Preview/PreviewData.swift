#if DEBUG
  import PantrioCore
  import SwiftData
  import SwiftUI

  @MainActor
  enum PreviewData {
    static let container: ModelContainer = {
      do {
        let container = try PantrioModelContainerFactory.makeInMemory()
        try SampleDataSeeder.seed(modelContext: container.mainContext)
        return container
      } catch {
        fatalError("Preview data could not be created: \(error.localizedDescription)")
      }
    }()

    static let appModel = AppModel(persistenceMode: .inMemory, persistenceMessage: nil)
    static let storeManager = StoreManager.preview
  }

  extension View {
    @MainActor
    func pantrioPreviewEnvironment() -> some View {
      environment(PreviewData.appModel)
        .environment(PreviewData.storeManager)
        .modelContainer(PreviewData.container)
    }
  }
#endif
