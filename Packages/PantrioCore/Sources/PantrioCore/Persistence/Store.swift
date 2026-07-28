#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class Store {
    public var id: UUID = UUID()
    public var name: String = ""
    public var address: String?
    public var notes: String?
    public var createdAt: Date = Date()
    public var lastModifiedAt: Date = Date()

    public var household: Household?

    @Relationship(deleteRule: .nullify, inverse: \Purchase.store)
    public var purchases: [Purchase] = []

    @Relationship(deleteRule: .nullify, inverse: \ShoppingListItem.targetStore)
    public var shoppingListItems: [ShoppingListItem] = []

    public init(
      id: UUID = UUID(),
      name: String,
      address: String? = nil,
      notes: String? = nil,
      createdAt: Date = .now,
      lastModifiedAt: Date = .now,
      household: Household? = nil
    ) {
      self.id = id
      self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
      self.address = address?.nilIfBlank
      self.notes = notes?.nilIfBlank
      self.createdAt = createdAt
      self.lastModifiedAt = lastModifiedAt
      self.household = household
    }
  }
#endif
