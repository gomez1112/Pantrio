#if canImport(SwiftData)
  import Foundation
  import SwiftData

  @MainActor
  public enum SampleDataSeeder {
    public static func seedIfNeeded(
      modelContext: ModelContext,
      now: Date = .now,
      calendar: Calendar = .current
    ) throws {
      var descriptor = FetchDescriptor<InventoryBatch>()
      descriptor.fetchLimit = 1
      guard try modelContext.fetch(descriptor).isEmpty else { return }
      try seed(modelContext: modelContext, now: now, calendar: calendar)
    }

    public static func seed(
      modelContext: ModelContext,
      now: Date = .now,
      calendar: Calendar = .current
    ) throws {
      let household = Household(
        name: "Gomez Household",
        defaultCurrencyCode: "USD",
        defaultExpirationReminderDays: 3,
        defaultStorageLocation: .refrigerator,
        automaticShoppingSuggestionsEnabled: true
      )
      modelContext.insert(household)

      let greenMarket = Store(
        name: "Green Market", address: "123 Main Street, Yonkers, NY", household: household)
      let neighborhoodGrocer = Store(name: "Neighborhood Grocer", household: household)
      let costco = Store(name: "Costco", household: household)
      let farmersStand = Store(name: "Sunday Farmers Stand", household: household)
      [greenMarket, neighborhoodGrocer, costco, farmersStand].forEach(modelContext.insert)

      var products: [String: FoodItem] = [:]
      func addProduct(
        _ name: String,
        brand: String? = nil,
        barcode: String? = nil,
        category: FoodCategory,
        location: StorageLocation,
        unit: InventoryUnit,
        shelfLifeDays: Int? = nil
      ) -> FoodItem {
        let item = FoodItem(
          name: name,
          brand: brand,
          barcode: barcode,
          category: category,
          defaultStorageLocation: location,
          defaultUnit: unit,
          defaultShelfLifeDays: shelfLifeDays,
          household: household
        )
        products[name] = item
        modelContext.insert(item)
        return item
      }

      let milk = addProduct(
        "2% Milk", brand: "Hudson Dairy", barcode: "012345678905", category: .dairy,
        location: .refrigerator, unit: .carton, shelfLifeDays: 10)
      let eggs = addProduct(
        "Large Eggs", brand: "Farm Fresh", category: .dairy, location: .refrigerator,
        unit: .carton, shelfLifeDays: 21)
      let yogurt = addProduct(
        "Greek Yogurt", brand: "Fage", category: .dairy, location: .refrigerator, unit: .item,
        shelfLifeDays: 14)
      let cheddar = addProduct(
        "Sharp Cheddar", brand: "Cabot", category: .dairy, location: .refrigerator, unit: .package,
        shelfLifeDays: 45)
      let butter = addProduct(
        "Unsalted Butter", category: .dairy, location: .refrigerator, unit: .package,
        shelfLifeDays: 60)
      let spinach = addProduct(
        "Baby Spinach", category: .produce, location: .refrigerator, unit: .bag,
        shelfLifeDays: 5)
      let romaine = addProduct(
        "Romaine Hearts", category: .produce, location: .refrigerator, unit: .package,
        shelfLifeDays: 7)
      let blueberries = addProduct(
        "Blueberries", category: .produce, location: .refrigerator, unit: .package,
        shelfLifeDays: 5)
      let strawberries = addProduct(
        "Strawberries", category: .produce, location: .refrigerator, unit: .package,
        shelfLifeDays: 4)
      let carrots = addProduct(
        "Carrots", category: .produce, location: .refrigerator, unit: .bag, shelfLifeDays: 21)
      let bellPeppers = addProduct(
        "Bell Peppers", category: .produce, location: .refrigerator, unit: .item,
        shelfLifeDays: 10)
      let bananas = addProduct(
        "Bananas", category: .produce, location: .counter, unit: .pound, shelfLifeDays: 5)
      let apples = addProduct(
        "Honeycrisp Apples", category: .produce, location: .counter, unit: .item,
        shelfLifeDays: 14)
      let bread = addProduct(
        "Whole Grain Bread", category: .bakery, location: .pantry, unit: .package,
        shelfLifeDays: 7)
      let tortillas = addProduct(
        "Flour Tortillas", category: .bakery, location: .pantry, unit: .package,
        shelfLifeDays: 14)
      let chicken = addProduct(
        "Chicken Breast", category: .meat, location: .freezer, unit: .pound, shelfLifeDays: 120)
      let groundTurkey = addProduct(
        "Ground Turkey", category: .meat, location: .freezer, unit: .pound, shelfLifeDays: 120)
      let salmon = addProduct(
        "Salmon Fillets", category: .seafood, location: .freezer, unit: .pound, shelfLifeDays: 90)
      let rice = addProduct(
        "Jasmine Rice", brand: "Golden Field", category: .grains, location: .pantry,
        unit: .bag, shelfLifeDays: 365)
      let pasta = addProduct(
        "Penne Pasta", category: .grains, location: .pantry, unit: .box, shelfLifeDays: 540)
      let oats = addProduct(
        "Old Fashioned Oats", category: .grains, location: .pantry, unit: .box, shelfLifeDays: 365)
      let flour = addProduct(
        "All-Purpose Flour", category: .grains, location: .pantry, unit: .bag, shelfLifeDays: 365)
      let blackBeans = addProduct(
        "Black Beans", category: .cannedGoods, location: .pantry, unit: .can, shelfLifeDays: 730)
      let tomatoSoup = addProduct(
        "Tomato Soup", category: .cannedGoods, location: .pantry, unit: .can, shelfLifeDays: 730)
      let dicedTomatoes = addProduct(
        "Diced Tomatoes", category: .cannedGoods, location: .pantry, unit: .can, shelfLifeDays: 730)
      let peas = addProduct(
        "Frozen Peas", category: .frozen, location: .freezer, unit: .bag, shelfLifeDays: 180)
      let waffles = addProduct(
        "Frozen Waffles", category: .frozen, location: .freezer, unit: .box, shelfLifeDays: 180)
      let pizza = addProduct(
        "Frozen Pizza", category: .frozen, location: .freezer, unit: .box, shelfLifeDays: 180)
      let coffee = addProduct(
        "Coffee Beans", category: .beverages, location: .pantry, unit: .bag, shelfLifeDays: 180)
      let orangeJuice = addProduct(
        "Orange Juice", category: .beverages, location: .refrigerator, unit: .bottle,
        shelfLifeDays: 14)
      let sparklingWater = addProduct(
        "Sparkling Water", category: .beverages, location: .pantry, unit: .can,
        shelfLifeDays: 365)
      let ketchup = addProduct(
        "Ketchup", category: .condiments, location: .refrigerator, unit: .bottle,
        shelfLifeDays: 180)
      let salsa = addProduct(
        "Salsa", category: .condiments, location: .refrigerator, unit: .bottle, shelfLifeDays: 30)
      let oliveOil = addProduct(
        "Olive Oil", category: .condiments, location: .pantry, unit: .bottle,
        shelfLifeDays: 365)
      let cinnamon = addProduct(
        "Cinnamon", category: .spices, location: .pantry, unit: .bottle, shelfLifeDays: 730)
      let chips = addProduct(
        "Tortilla Chips", category: .snacks, location: .pantry, unit: .bag, shelfLifeDays: 60)
      let granolaBars = addProduct(
        "Granola Bars", category: .snacks, location: .pantry, unit: .box, shelfLifeDays: 180)
      let hummus = addProduct(
        "Hummus", category: .other, location: .refrigerator, unit: .item, shelfLifeDays: 10)
      let dishSoap = addProduct(
        "Dish Soap", category: .household, location: .other, unit: .bottle, shelfLifeDays: nil)

      let purchase1 = addPurchase(
        store: greenMarket,
        daysAgo: 2,
        subtotal: "87.43",
        tax: "1.38",
        discounts: "5.00",
        total: "83.81",
        method: .receipt,
        household: household,
        modelContext: modelContext,
        calendar: calendar,
        now: now
      )
      let purchase2 = addPurchase(
        store: costco,
        daysAgo: 9,
        subtotal: "142.18",
        tax: "3.92",
        discounts: "0.00",
        total: "146.10",
        method: .manual,
        household: household,
        modelContext: modelContext,
        calendar: calendar,
        now: now
      )
      let purchase3 = addPurchase(
        store: neighborhoodGrocer,
        daysAgo: 17,
        subtotal: "58.61",
        tax: "0.89",
        discounts: "2.50",
        total: "57.00",
        method: .receipt,
        household: household,
        modelContext: modelContext,
        calendar: calendar,
        now: now
      )
      let purchase4 = addPurchase(
        store: farmersStand,
        daysAgo: 24,
        subtotal: "31.75",
        tax: "0.00",
        discounts: "0.00",
        total: "31.75",
        method: .manual,
        household: household,
        modelContext: modelContext,
        calendar: calendar,
        now: now
      )
      let purchase5 = addPurchase(
        store: greenMarket,
        daysAgo: 38,
        subtotal: "73.20",
        tax: "1.12",
        discounts: "3.00",
        total: "71.32",
        method: .receipt,
        household: household,
        modelContext: modelContext,
        calendar: calendar,
        now: now
      )
      let purchase6 = addPurchase(
        store: neighborhoodGrocer,
        daysAgo: 63,
        subtotal: "66.48",
        tax: "1.04",
        discounts: "0.00",
        total: "67.52",
        method: .manual,
        household: household,
        modelContext: modelContext,
        calendar: calendar,
        now: now
      )

      let lineSpecs: [(Purchase, FoodItem, String, Decimal, InventoryUnit, String, FoodCategory)] = [
        (purchase1, milk, "MILK 2%", 1, .carton, "4.99", .dairy),
        (purchase1, eggs, "LARGE EGGS", 2, .carton, "7.00", .dairy),
        (purchase1, spinach, "BABY SPINACH", 1, .bag, "4.49", .produce),
        (purchase1, blueberries, "BLUEBERRIES", 1, .package, "5.99", .produce),
        (purchase1, chicken, "CHICKEN BREAST", money("3.25"), .pound, "18.82", .meat),
        (purchase1, orangeJuice, "ORANGE JUICE", 1, .bottle, "4.79", .beverages),
        (purchase1, hummus, "HUMMUS", 1, .item, "3.99", .other),
        (purchase2, rice, "JASMINE RICE", 1, .bag, "16.99", .grains),
        (purchase2, coffee, "COFFEE BEANS", 2, .bag, "25.98", .beverages),
        (purchase2, salmon, "SALMON FILLETS", money("2.40"), .pound, "27.42", .seafood),
        (purchase2, peas, "FROZEN PEAS", 2, .bag, "6.98", .frozen),
        (purchase2, waffles, "FROZEN WAFFLES", 2, .box, "9.98", .frozen),
        (purchase2, sparklingWater, "SPARKLING WATER", 24, .can, "12.99", .beverages),
        (purchase3, bread, "WHOLE GRAIN BREAD", 1, .package, "5.49", .bakery),
        (purchase3, pasta, "PENNE PASTA", 3, .box, "5.97", .grains),
        (purchase3, tomatoSoup, "TOMATO SOUP", 6, .can, "10.74", .cannedGoods),
        (purchase3, dicedTomatoes, "DICED TOMATOES", 4, .can, "7.16", .cannedGoods),
        (purchase3, granolaBars, "GRANOLA BARS", 1, .box, "6.49", .snacks),
        (purchase4, bananas, "BANANAS", money("2.15"), .pound, "1.72", .produce),
        (purchase4, apples, "HONEYCRISP APPLES", 8, .item, "8.99", .produce),
        (purchase4, carrots, "CARROTS", 1, .bag, "2.99", .produce),
        (purchase4, bellPeppers, "BELL PEPPERS", 4, .item, "5.00", .produce),
        (purchase5, tortillas, "FLOUR TORTILLAS", 2, .package, "7.98", .bakery),
        (purchase5, blackBeans, "BLACK BEANS", 8, .can, "11.92", .cannedGoods),
        (purchase5, salsa, "SALSA", 1, .bottle, "4.99", .condiments),
        (purchase5, chips, "TORTILLA CHIPS", 2, .bag, "8.98", .snacks),
        (purchase5, groundTurkey, "GROUND TURKEY", 2, .pound, "12.98", .meat),
        (purchase6, oats, "OLD FASHIONED OATS", 1, .box, "5.49", .grains),
        (purchase6, flour, "ALL-PURPOSE FLOUR", 1, .bag, "4.99", .grains),
        (purchase6, butter, "UNSALTED BUTTER", 2, .package, "9.98", .dairy),
        (purchase6, ketchup, "KETCHUP", 1, .bottle, "3.99", .condiments),
        (purchase6, oliveOil, "OLIVE OIL", 1, .bottle, "11.99", .condiments),
        (purchase6, cinnamon, "CINNAMON", 1, .bottle, "4.49", .spices),
        (purchase6, dishSoap, "DISH SOAP", 1, .bottle, "5.99", .household),
      ]

      var linesByName: [String: PurchaseLineItem] = [:]
      for spec in lineSpecs {
        let line = PurchaseLineItem(
          rawReceiptDescription: spec.2,
          normalizedItemName: spec.1.name,
          foodItem: spec.1,
          quantity: spec.3,
          unit: spec.4,
          totalPrice: money(spec.5),
          category: spec.6,
          purchase: spec.0
        )
        linesByName[spec.1.name] = line
        modelContext.insert(line)
      }

      func line(_ name: String) -> PurchaseLineItem? { linesByName[name] }
      addBatch(milk, quantity: 1, unit: .carton, daysAgo: 2, expiresIn: 2, price: "4.99", threshold: 1, purchase: purchase1, line: line(milk.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(milk, quantity: 1, unit: .carton, daysAgo: 1, expiresIn: 9, price: "5.19", threshold: 1, purchase: nil, line: nil, household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(eggs, quantity: 2, unit: .carton, daysAgo: 2, expiresIn: 14, price: "7.00", threshold: 1, purchase: purchase1, line: line(eggs.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(yogurt, quantity: 2, unit: .item, daysAgo: 8, expiresIn: 1, price: "3.98", threshold: 1, purchase: nil, line: nil, household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(cheddar, quantity: 1, unit: .package, daysAgo: 11, expiresIn: 28, price: "5.99", threshold: 1, purchase: nil, line: nil, household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(butter, quantity: 2, unit: .package, daysAgo: 63, expiresIn: 45, price: "9.98", threshold: 1, purchase: purchase6, line: line(butter.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(spinach, quantity: 1, unit: .bag, daysAgo: 2, expiresIn: 1, price: "4.49", threshold: 1, purchase: purchase1, line: line(spinach.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(romaine, quantity: 1, unit: .package, daysAgo: 5, expiresIn: 3, price: "4.29", threshold: 1, purchase: nil, line: nil, household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(blueberries, quantity: 1, unit: .package, daysAgo: 2, expiresIn: 0, price: "5.99", threshold: 1, purchase: purchase1, line: line(blueberries.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(strawberries, quantity: 1, unit: .package, daysAgo: 6, expiresIn: -1, price: "4.99", threshold: 1, purchase: nil, line: nil, household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(carrots, quantity: 1, unit: .bag, daysAgo: 24, expiresIn: 7, price: "2.99", threshold: 1, purchase: purchase4, line: line(carrots.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(bellPeppers, quantity: 3, unit: .item, daysAgo: 24, expiresIn: 2, price: "5.00", threshold: 1, purchase: purchase4, line: line(bellPeppers.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(bananas, quantity: money("2.15"), unit: .pound, daysAgo: 24, expiresIn: -2, price: "1.72", threshold: money("0.5"), purchase: purchase4, line: line(bananas.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(apples, quantity: 8, unit: .item, daysAgo: 24, expiresIn: 8, price: "8.99", threshold: 3, purchase: purchase4, line: line(apples.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(bread, quantity: 1, unit: .package, daysAgo: 17, expiresIn: 2, price: "5.49", threshold: 1, purchase: purchase3, line: line(bread.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(tortillas, quantity: 2, unit: .package, daysAgo: 38, expiresIn: 9, price: "7.98", threshold: 1, purchase: purchase5, line: line(tortillas.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(chicken, quantity: money("3.25"), unit: .pound, daysAgo: 2, expiresIn: 88, price: "18.82", threshold: 1, purchase: purchase1, line: line(chicken.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(groundTurkey, quantity: 2, unit: .pound, daysAgo: 38, expiresIn: 65, price: "12.98", threshold: 1, purchase: purchase5, line: line(groundTurkey.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(salmon, quantity: money("2.40"), unit: .pound, daysAgo: 9, expiresIn: 75, price: "27.42", threshold: 1, purchase: purchase2, line: line(salmon.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(rice, quantity: 1, unit: .bag, daysAgo: 9, expiresIn: nil, price: "16.99", threshold: money("0.25"), purchase: purchase2, line: line(rice.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(pasta, quantity: 3, unit: .box, daysAgo: 17, expiresIn: nil, price: "5.97", threshold: 1, purchase: purchase3, line: line(pasta.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(oats, quantity: 1, unit: .box, daysAgo: 63, expiresIn: nil, price: "5.49", threshold: 1, purchase: purchase6, line: line(oats.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(flour, quantity: 1, unit: .bag, daysAgo: 63, expiresIn: nil, price: "4.99", threshold: money("0.25"), purchase: purchase6, line: line(flour.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(blackBeans, quantity: 8, unit: .can, daysAgo: 38, expiresIn: nil, price: "11.92", threshold: 3, purchase: purchase5, line: line(blackBeans.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(tomatoSoup, quantity: 6, unit: .can, daysAgo: 17, expiresIn: nil, price: "10.74", threshold: 2, purchase: purchase3, line: line(tomatoSoup.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(dicedTomatoes, quantity: 4, unit: .can, daysAgo: 17, expiresIn: nil, price: "7.16", threshold: 2, purchase: purchase3, line: line(dicedTomatoes.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(peas, quantity: 2, unit: .bag, daysAgo: 9, expiresIn: 120, price: "6.98", threshold: 1, purchase: purchase2, line: line(peas.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(waffles, quantity: 2, unit: .box, daysAgo: 9, expiresIn: 150, price: "9.98", threshold: 1, purchase: purchase2, line: line(waffles.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(pizza, quantity: 1, unit: .box, daysAgo: 14, expiresIn: 100, price: "6.99", threshold: 1, purchase: nil, line: nil, household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(coffee, quantity: 2, unit: .bag, daysAgo: 9, expiresIn: nil, price: "25.98", threshold: 1, purchase: purchase2, line: line(coffee.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(orangeJuice, quantity: 1, unit: .bottle, daysAgo: 2, expiresIn: 5, price: "4.79", threshold: 1, purchase: purchase1, line: line(orangeJuice.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(sparklingWater, quantity: 24, unit: .can, daysAgo: 9, expiresIn: nil, price: "12.99", threshold: 6, purchase: purchase2, line: line(sparklingWater.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(ketchup, quantity: 1, unit: .bottle, daysAgo: 63, expiresIn: 90, price: "3.99", threshold: 1, purchase: purchase6, line: line(ketchup.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(salsa, quantity: 1, unit: .bottle, daysAgo: 38, expiresIn: 4, price: "4.99", threshold: 1, purchase: purchase5, line: line(salsa.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(oliveOil, quantity: 1, unit: .bottle, daysAgo: 63, expiresIn: nil, price: "11.99", threshold: money("0.25"), purchase: purchase6, line: line(oliveOil.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(cinnamon, quantity: 1, unit: .bottle, daysAgo: 63, expiresIn: nil, price: "4.49", threshold: money("0.25"), purchase: purchase6, line: line(cinnamon.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(chips, quantity: 2, unit: .bag, daysAgo: 38, expiresIn: 45, price: "8.98", threshold: 1, purchase: purchase5, line: line(chips.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(granolaBars, quantity: 1, unit: .box, daysAgo: 17, expiresIn: 90, price: "6.49", threshold: 1, purchase: purchase3, line: line(granolaBars.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(hummus, quantity: 1, unit: .item, daysAgo: 2, expiresIn: 3, price: "3.99", threshold: 1, purchase: purchase1, line: line(hummus.name), household: household, modelContext: modelContext, calendar: calendar, now: now)
      addBatch(dishSoap, quantity: 1, unit: .bottle, daysAgo: 63, expiresIn: nil, price: "5.99", threshold: 1, purchase: purchase6, line: line(dishSoap.name), household: household, modelContext: modelContext, calendar: calendar, now: now)

      addShoppingItems(
        household: household,
        greenMarket: greenMarket,
        neighborhoodGrocer: neighborhoodGrocer,
        costco: costco,
        modelContext: modelContext
      )
      addWasteRecords(household: household, calendar: calendar, now: now, modelContext: modelContext)
      addBarcodeHistory(items: [milk, eggs, rice, coffee, orangeJuice], modelContext: modelContext, calendar: calendar, now: now)

      try modelContext.save()
    }

    private static func addPurchase(
      store: Store,
      daysAgo: Int,
      subtotal: String,
      tax: String,
      discounts: String,
      total: String,
      method: PurchaseImportMethod,
      household: Household,
      modelContext: ModelContext,
      calendar: Calendar,
      now: Date
    ) -> Purchase {
      let purchase = Purchase(
        storeName: store.name,
        purchaseDate: calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now,
        subtotal: money(subtotal),
        tax: money(tax),
        discounts: money(discounts),
        total: money(total),
        importMethod: method,
        household: household,
        store: store
      )
      modelContext.insert(purchase)
      return purchase
    }

    private static func addBatch(
      _ item: FoodItem,
      quantity: Decimal,
      unit: InventoryUnit,
      daysAgo: Int,
      expiresIn: Int?,
      price: String,
      threshold: Decimal?,
      purchase: Purchase?,
      line: PurchaseLineItem?,
      household: Household,
      modelContext: ModelContext,
      calendar: Calendar,
      now: Date
    ) {
      let batch = InventoryBatch(
        foodItem: item,
        itemNameSnapshot: item.name,
        brandSnapshot: item.brand,
        category: item.category,
        quantity: quantity,
        unit: unit,
        storageLocation: item.defaultStorageLocation,
        purchaseDate: calendar.date(byAdding: .day, value: -daysAgo, to: now) ?? now,
        expirationDate: expiresIn.map { calendar.date(byAdding: .day, value: $0, to: now) ?? now },
        expirationDateKind: .bestBy,
        totalPrice: money(price),
        lowStockThreshold: threshold,
        household: household,
        purchase: purchase,
        sourceLineItem: line
      )
      line?.createdInventoryBatch = batch
      modelContext.insert(batch)
    }

    private static func addShoppingItems(
      household: Household,
      greenMarket: Store,
      neighborhoodGrocer: Store,
      costco: Store,
      modelContext: ModelContext
    ) {
      let items = [
        ShoppingListItem(name: "Avocados", requestedQuantity: 4, unit: .item, category: .produce, estimatedPrice: money("6.99"), sortOrder: 0, household: household, targetStore: greenMarket),
        ShoppingListItem(name: "Lemons", requestedQuantity: 6, unit: .item, category: .produce, estimatedPrice: money("3.99"), sortOrder: 1, household: household, targetStore: greenMarket),
        ShoppingListItem(name: "Half & Half", requestedQuantity: 1, unit: .carton, category: .dairy, estimatedPrice: money("4.29"), sortOrder: 2, household: household, targetStore: neighborhoodGrocer),
        ShoppingListItem(name: "Peanut Butter", requestedQuantity: 1, unit: .bottle, category: .condiments, estimatedPrice: money("5.49"), sortOrder: 3, household: household, targetStore: neighborhoodGrocer),
        ShoppingListItem(name: "Cereal", requestedQuantity: 2, unit: .box, category: .grains, estimatedPrice: money("8.98"), sortOrder: 4, household: household, targetStore: costco),
        ShoppingListItem(name: "Paper Towels", requestedQuantity: 1, unit: .package, category: .household, estimatedPrice: money("18.99"), sortOrder: 5, household: household, targetStore: costco),
        ShoppingListItem(name: "Cilantro", requestedQuantity: 1, unit: .package, category: .produce, estimatedPrice: money("1.49"), sortOrder: 6, household: household, targetStore: greenMarket),
        ShoppingListItem(name: "Mozzarella", requestedQuantity: 1, unit: .package, category: .dairy, estimatedPrice: money("4.99"), sortOrder: 7, household: household, targetStore: neighborhoodGrocer),
      ]
      items.forEach(modelContext.insert)

      let completed = ShoppingListItem(
        name: "Trash Bags", requestedQuantity: 1, unit: .box, category: .household,
        isCompleted: true, estimatedPrice: money("9.99"), sortOrder: 8, household: household,
        targetStore: costco)
      modelContext.insert(completed)
    }

    private static func addWasteRecords(
      household: Household,
      calendar: Calendar,
      now: Date,
      modelContext: ModelContext
    ) {
      let records: [(String, FoodCategory, StorageLocation, Decimal, InventoryUnit, Int, WasteReason, String, String)] = [
        ("Strawberries", .produce, .refrigerator, 1, .package, 18, .spoiled, "4.49", "Found behind other produce"),
        ("Bagged Salad", .produce, .refrigerator, 1, .bag, 31, .spoiled, "3.99", "Wilted before dinner plans changed"),
        ("Leftover Chili", .other, .refrigerator, 2, .serving, 9, .discarded, "5.50", "Too old to keep"),
        ("Bananas", .produce, .counter, 1, .pound, 44, .spoiled, "0.85", "Overripe"),
        ("Greek Yogurt", .dairy, .refrigerator, 1, .item, 52, .consumed, "1.99", "Used for breakfast"),
      ]

      for record in records {
        modelContext.insert(
          WasteRecord(
            itemNameSnapshot: record.0,
            category: record.1,
            storageLocation: record.2,
            quantity: record.3,
            unit: record.4,
            date: calendar.date(byAdding: .day, value: -record.5, to: now) ?? now,
            reason: record.6,
            estimatedValue: money(record.7),
            note: record.8,
            household: household
          ))
      }
    }

    private static func addBarcodeHistory(
      items: [FoodItem],
      modelContext: ModelContext,
      calendar: Calendar,
      now: Date
    ) {
      for (offset, item) in items.enumerated() {
        let record = BarcodeScanRecord(
          rawValue: item.barcode ?? "0000000000\(offset)",
          normalizedValue: item.barcode ?? "0000000000\(offset)",
          scannedAt: calendar.date(byAdding: .day, value: -offset, to: now) ?? now,
          matchedKnownProduct: true,
          foodItemID: item.id,
          household: item.household
        )
        modelContext.insert(record)
      }
    }

    private static func money(_ value: String) -> Decimal {
      Decimal(string: value, locale: Locale(identifier: "en_US_POSIX")) ?? .zero
    }
  }
#endif
