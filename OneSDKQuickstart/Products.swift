import OneSDK

/// A product this sample sells.
///
/// ``Products`` holds the list. ``ProductQuery`` looks the products up in the store, and ``PurchaseFlow`` uses
/// ``consumable`` to pick how to finish a purchase (`consume` or `acknowledge`).
struct Product: Sendable, Hashable {
    /// The product ID registered in App Store Connect.
    let productId: String
    /// The type the product is registered with: consumables are `.inapp`, auto-renewable subscriptions are `.subs`.
    let type: ProductType
    /// `true` if the product can be bought again, so it is consumed. `false` means acknowledge.
    let consumable: Bool
}

/// The products this sample sells; all product IDs live in this one file.
///
/// They are test products registered in App Store Connect for this app (and in `Products.storekit` for the simulator).
/// The store does not tell whether your app treats a product as something to use up, so the app decides it here.
/// Names and prices are not kept here: the screens show the ones the store returns.
enum Products {
    /// Coin packs. They can be bought again, so they are consumed.
    static let coinPacks: [Product] = [
        Product(productId: "coin_pack_starter", type: .inapp, consumable: true),
        Product(productId: "coin_pack_small", type: .inapp, consumable: true),
        Product(productId: "coin_pack_medium", type: .inapp, consumable: true),
        Product(productId: "coin_pack_large", type: .inapp, consumable: true),
        Product(productId: "coin_pack_mega", type: .inapp, consumable: true),
    ]

    /// Character subscriptions. Each one unlocks a character while it is active; they are acknowledged.
    ///
    /// Each is in its own subscription group in App Store Connect, so they are independent: owning one does not replace another.
    static let characterSubscriptions: [Product] = [
        Product(productId: "sub_char_hopper", type: .subs, consumable: false),
        Product(productId: "sub_char_drifter", type: .subs, consumable: false),
        Product(productId: "sub_char_warden", type: .subs, consumable: false),
        Product(productId: "sub_char_allpass", type: .subs, consumable: false),
    ]

    /// All products, in the order the Purchase screen shows them.
    static let all: [Product] = coinPacks + characterSubscriptions

    /// The product types this sample queries, one call per type.
    static let types: [ProductType] = [.inapp, .subs]

    /// Finds a product by its ID; `nil` if this sample does not sell it.
    static func find(_ productId: String) -> Product? {
        all.first { $0.productId == productId }
    }
}
