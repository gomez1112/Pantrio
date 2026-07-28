import PantrioCore
import StoreKit
import SwiftData
import SwiftUI

@main
@MainActor
struct PantrioApp: App {
  @State private var appModel: AppModel
  @State private var storeManager: StoreManager
  private let modelContainer: ModelContainer

  init() {
    do {
      let result = try PantrioModelContainerFactory.makeProduction(
        configuration: PantrioPersistenceConfiguration(
          appGroupIdentifier: AppConstants.appGroupIdentifier,
          cloudKitContainerIdentifier: AppConstants.cloudKitContainerIdentifier
        )
      )
      modelContainer = result.container
      _appModel = State(
        initialValue: AppModel(
          persistenceMode: result.mode,
          persistenceMessage: result.initializationMessage
        ))
      _storeManager = State(initialValue: StoreManager())
    } catch {
      let startupError = error
      do {
        modelContainer = try PantrioModelContainerFactory.makeInMemory()
        _appModel = State(
          initialValue: AppModel(
            persistenceMode: .inMemory,
            persistenceMessage: nil,
            startupFailureMessage:
              "Pantrio could not open a durable local data store. No grocery data will be accepted in this recovery session. Check available storage and the App Group capability, then reopen the app. Details: \(startupError.localizedDescription)"
          ))
        _storeManager = State(initialValue: StoreManager())
      } catch {
        fatalError(
          "Pantrio could not create its recovery interface: \(error.localizedDescription)"
        )
      }
    }
  }

  var body: some Scene {
    WindowGroup {
      BootstrapView()
        .environment(appModel)
        .environment(storeManager)
        .modelContainer(modelContainer)
        .onOpenURL { appModel.handle(url: $0) }
        .task { await storeManager.start() }
    }
    .commands {
      PantrioCommands(appModel: appModel)
    }

    #if os(macOS)
      Settings {
        SettingsView()
          .environment(appModel)
          .environment(storeManager)
          .modelContainer(modelContainer)
      }
    #endif
  }
}
