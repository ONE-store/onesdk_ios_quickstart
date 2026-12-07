import OneSDK
import SwiftUI

/// Purchases the user starts on the app's App Store page (promoted in-app purchases), for the Purchase screen.
///
/// App Store opens the app and hands over only the product: the app has to buy it, or nothing is bought.
/// The SDK gives the product to `AppStorePromotedPurchaseListener`, and the app buys it with the usual `purchase` call.
/// To put the purchase off (the game is loading, or a tutorial runs), keep the product and call `purchase` later; there is no separate call for that.
///
/// - ``QuickstartApp`` calls ``start()`` once, right after `purchase.configure`. A product that arrived before the listener was set
///   is kept by the SDK and handed over as soon as it is set, so the purchase that launched the app is not lost.
/// - The Purchase screen lists ``waiting`` under "Started on App Store" and buys one with ``PurchaseFlow/buy(_:with:)``;
///   ``remove(productId:)`` takes it off the list once it is bought or the user does not want it.
///
/// iOS 16.4 and later (``AppStoreFeatures/isPromotedPurchaseSupported``); on older versions the listener is never called.
/// To test on a device with a sandbox Apple Account, open this link in Safari:
/// `itms-services://?action=purchaseIntent&bundleId=<bundle ID>&productIdentifier=<product ID>`.
@MainActor
final class PromotedPurchases: NSObject, ObservableObject, AppStorePromotedPurchaseListener {
    static let shared = PromotedPurchases()

    /// The products the user asked for on App Store and has not bought yet, oldest first.
    @Published private(set) var waiting: [ProductDetails] = []

    /// Sets this object as the promoted purchase listener. The SDK keeps a strong reference to it, so pass an object that lives as long as the app.
    func start() {
        guard let extensions = AppStoreFeatures.extensions else { return }
        CallLog.shared.call("setPromotedPurchaseListener", "supported=\(extensions.isPromotedPurchaseSupported)")
        extensions.setPromotedPurchaseListener(self)
    }

    /// The user tapped this product on the app's App Store page. Called on the main thread, once per product.
    func promotedPurchaseDidArrive(_ product: ProductDetails) {
        CallLog.shared.value("promotedPurchaseDidArrive", "productId=\(product.productId)")
        waiting.removeAll { $0.productId == product.productId }
        waiting.append(product)
    }

    /// Takes a product off the list: the user bought it, or does not want it.
    func remove(productId: String) {
        waiting.removeAll { $0.productId == productId }
    }
}
