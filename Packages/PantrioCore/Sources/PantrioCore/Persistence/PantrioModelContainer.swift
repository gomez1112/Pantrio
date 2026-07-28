#if canImport(SwiftData)
  import Foundation
  import SwiftData

  public struct PantrioPersistenceConfiguration: Sendable, Hashable {
    public var appGroupIdentifier: String
    public var cloudKitContainerIdentifier: String
    public var storeName: String

    public init(
      appGroupIdentifier: String,
      cloudKitContainerIdentifier: String,
      storeName: String = "Pantrio"
    ) {
      self.appGroupIdentifier = appGroupIdentifier
      self.cloudKitContainerIdentifier = cloudKitContainerIdentifier
      self.storeName = storeName
    }
  }

  public enum PantrioStoreMode: String, Sendable, Hashable {
    case cloudKit
    case localFallback
    case inMemory
  }

  public struct PantrioContainerResult {
    public let container: ModelContainer
    public let mode: PantrioStoreMode
    public let initializationMessage: String?

    public init(container: ModelContainer, mode: PantrioStoreMode, initializationMessage: String?) {
      self.container = container
      self.mode = mode
      self.initializationMessage = initializationMessage
    }
  }

  @MainActor
  public enum PantrioModelContainerFactory {
    public static func makeProduction(
      configuration: PantrioPersistenceConfiguration
    ) throws -> PantrioContainerResult {
      let schema = PantrioSchema.schema
      do {
        let cloudConfiguration = ModelConfiguration(
          configuration.storeName,
          schema: schema,
          isStoredInMemoryOnly: false,
          allowsSave: true,
          groupContainer: .identifier(configuration.appGroupIdentifier),
          cloudKitDatabase: .private(configuration.cloudKitContainerIdentifier)
        )
        let container = try ModelContainer(for: schema, configurations: [cloudConfiguration])
        return PantrioContainerResult(
          container: container, mode: .cloudKit, initializationMessage: nil)
      } catch {
        let localConfiguration = ModelConfiguration(
          "\(configuration.storeName)-Local",
          schema: schema,
          isStoredInMemoryOnly: false,
          allowsSave: true,
          groupContainer: .identifier(configuration.appGroupIdentifier),
          cloudKitDatabase: .none
        )
        let container = try ModelContainer(for: schema, configurations: [localConfiguration])
        return PantrioContainerResult(
          container: container,
          mode: .localFallback,
          initializationMessage:
            "iCloud sync could not be started. Pantrio is using local storage. Details: \(error.localizedDescription)"
        )
      }
    }

    public static func makeInMemory() throws -> ModelContainer {
      let schema = PantrioSchema.schema
      let configuration = ModelConfiguration(
        "Pantrio-Preview",
        schema: schema,
        isStoredInMemoryOnly: true,
        allowsSave: true,
        cloudKitDatabase: .none
      )
      return try ModelContainer(for: schema, configurations: [configuration])
    }
  }
#endif
