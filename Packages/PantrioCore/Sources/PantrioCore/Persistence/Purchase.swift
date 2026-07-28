#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @Model
  public final class Purchase {
    public var id: UUID = UUID()
    public var storeName: String = ""
    public var purchaseDate: Date = Date()
    public var subtotal: Decimal = Decimal.zero
    public var tax: Decimal = Decimal.zero
    public var discounts: Decimal = Decimal.zero
    public var total: Decimal = Decimal.zero
    public var currencyCode: String = "USD"
    @Attribute(.externalStorage) public var receiptData: Data?
    public var receiptFileName: String?
    public var receiptUTTypeIdentifier: String?
    public var recognizedReceiptText: String?
    public var retainsOriginalReceipt: Bool = false
    public var importMethodRawValue: String = PurchaseImportMethod.manual.rawValue
    public var createdAt: Date = Date()
    public var lastModifiedAt: Date = Date()

    public var household: Household?
    public var store: Store?

    @Relationship(deleteRule: .cascade, inverse: \PurchaseLineItem.purchase)
    public var lineItems: [PurchaseLineItem] = []

    @Relationship(deleteRule: .nullify, inverse: \InventoryBatch.purchase)
    public var inventoryBatches: [InventoryBatch] = []

    public init(
      id: UUID = UUID(),
      storeName: String,
      purchaseDate: Date = .now,
      subtotal: Decimal = .zero,
      tax: Decimal = .zero,
      discounts: Decimal = .zero,
      total: Decimal = .zero,
      currencyCode: String = "USD",
      receiptData: Data? = nil,
      receiptFileName: String? = nil,
      receiptUTTypeIdentifier: String? = nil,
      recognizedReceiptText: String? = nil,
      retainsOriginalReceipt: Bool = false,
      importMethod: PurchaseImportMethod = .manual,
      createdAt: Date = .now,
      lastModifiedAt: Date = .now,
      household: Household? = nil,
      store: Store? = nil
    ) {
      self.id = id
      self.storeName = storeName.trimmingCharacters(in: .whitespacesAndNewlines)
      self.purchaseDate = purchaseDate
      self.subtotal = subtotal
      self.tax = tax
      self.discounts = discounts.magnitudeValue
      self.total = total
      self.currencyCode = currencyCode
      self.receiptData = receiptData
      self.receiptFileName = receiptFileName
      self.receiptUTTypeIdentifier = receiptUTTypeIdentifier
      self.recognizedReceiptText = recognizedReceiptText
      self.retainsOriginalReceipt = retainsOriginalReceipt
      self.importMethodRawValue = importMethod.rawValue
      self.createdAt = createdAt
      self.lastModifiedAt = lastModifiedAt
      self.household = household
      self.store = store
    }

    public var importMethod: PurchaseImportMethod {
      get { PurchaseImportMethod(rawValue: importMethodRawValue) ?? .manual }
      set {
        importMethodRawValue = newValue.rawValue
        touch()
      }
    }

    public var calculatedTotal: Decimal {
      PurchaseRules.calculatedTotal(subtotal: subtotal, tax: tax, discounts: discounts)
    }

    public var isBalanced: Bool {
      PurchaseRules.isBalanced(
        PurchaseAmounts(subtotal: subtotal, tax: tax, discounts: discounts, total: total))
    }

    public func recalculateFromLineItems() {
      subtotal = PurchaseRules.subtotal(
        from: lineItems.filter { $0.kind != .discount }.map(\.totalPrice))
      discounts = lineItems.filter { $0.kind == .discount }.reduce(.zero) {
        $0 + $1.totalPrice.magnitudeValue
      }
      total = PurchaseRules.calculatedTotal(subtotal: subtotal, tax: tax, discounts: discounts)
      touch()
    }

    public func touch(at date: Date = .now) {
      lastModifiedAt = date
    }
  }
#endif
