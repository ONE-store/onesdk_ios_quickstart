import Foundation
import OneSDK

/// What the Purchase options sheet lets the user set, turned into `PurchaseParams`.
///
/// - `quantity`: consumables only, 1 to 10 (App Store's limit). A subscription is always 1.
/// - `appAccountToken`: a UUID that ties the purchase to your user. It comes back on the purchase
///   (`AppStoreExtensions.appAccountToken(of:)`) and in App Store Server API notifications, so your server can tell whose purchase it is.
///   This sample makes a new one per purchase; your app uses one stable UUID per user account.
/// - `simulatesAskToBuyInSandbox`: makes a sandbox purchase wait for a parent's approval, to test pending purchases.
///   It has no effect outside the sandbox.
///
/// Immutable; thread-safe.
struct PurchaseOptions: Equatable, Sendable {
    var quantity = 1
    var sendAppAccountToken = false
    var appAccountToken = UUID()
    var simulateAskToBuy = false

    /// The quantity this product accepts: the chosen one for a consumable, 1 for a subscription.
    func quantity(for details: ProductDetails) -> Int {
        details.type == .subs ? 1 : quantity
    }

    /// The parameters for `OneSdk.purchase.purchase(_:from:)`.
    func params(for details: ProductDetails) -> PurchaseParams {
        let storeOptions = AppStorePurchaseOptions(appAccountToken: sendAppAccountToken ? appAccountToken : nil,
                                                   simulatesAskToBuyInSandbox: simulateAskToBuy)
        return PurchaseParams(product: details, quantity: quantity(for: details), subscriptionUpdate: nil, storeOptions: storeOptions)
    }

    /// The Swift code that builds the same parameters, for the sheet's code preview.
    func code(for details: ProductDetails) -> String {
        var arguments = ["product: details"]
        if quantity(for: details) != 1 { arguments.append("quantity: \(quantity(for: details))") }
        var options: [String] = []
        if sendAppAccountToken { options.append("appAccountToken: userToken") }
        if simulateAskToBuy { options.append("simulatesAskToBuyInSandbox: true") }
        if !options.isEmpty {
            if !sendAppAccountToken { options.insert("appAccountToken: nil", at: 0) }
            if !simulateAskToBuy { options.append("simulatesAskToBuyInSandbox: false") }
            arguments.append("storeOptions: AppStorePurchaseOptions(\n        \(options.joined(separator: ",\n        ")))")
        }
        return "PurchaseParams(\(arguments.joined(separator: ",\n    ")))"
    }
}
