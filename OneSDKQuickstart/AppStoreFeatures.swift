import OneSDK
import UIKit

/// What App Store alone has: `AppStoreExtensions`, for the Store extensions screen.
///
/// `OneSdk.purchase.storeExtensions(AppStoreExtensions.self)` returns `nil` in a build for another store, so one `nil` check decides
/// what the screen shows. On Android the same call with `OneStoreExtensions` gives ONE store's features (license, sign-in, update).
/// Restoring purchases is on the Purchases screen (``PurchaseRestore/restore()``); managing subscriptions is store-neutral (``PurchaseFlow``).
/// Purchases the user starts on the app's App Store page are in ``PromotedPurchases``.
@MainActor
enum AppStoreFeatures {
    /// App Store's extensions, or `nil` if this build is not for App Store.
    static var extensions: (any AppStoreExtensions)? {
        OneSdk.purchase.storeExtensions(AppStoreExtensions.self)
    }

    /// Opens App Store's refund request sheet for a purchase.
    ///
    /// When App Store grants the refund, the purchase arrives later through the purchases updated listener as `.refunded`;
    /// take the item back there. The result here only tells whether the user sent the request.
    static func requestRefund(_ purchase: PurchaseData) async -> AppStoreResult? {
        guard let extensions, let scene = activeWindowScene() else { return nil }
        return await CallLog.shared.record("beginRefundRequest", "productId=\(purchase.productId) orderId=\(purchase.orderId)") {
            await extensions.beginRefundRequest(for: purchase, in: scene)
        }
    }

    /// The `appAccountToken` sent with the purchase (Purchase options sheet), or `nil` if none was sent.
    static func appAccountToken(of purchase: PurchaseData) -> UUID? {
        extensions?.appAccountToken(of: purchase)
    }

    /// When a subscription ends or renews next, or `nil` for a one-time purchase.
    static func expirationDate(of purchase: PurchaseData) -> Date? {
        extensions?.expirationDate(of: purchase)
    }

    /// `false` if this device cannot make payments: Screen Time or device management turned purchases off.
    ///
    /// Read it each time the shop opens (the setting can change while the app runs) and hide the buy buttons when it is `false`.
    /// A device that cannot pay can still list and restore what the user owns; a purchase tried there fails with `.purchaseNotAllowed`.
    /// `true` in a build for another store.
    static var canMakePayments: Bool {
        extensions?.canMakePayments ?? true
    }

    /// The App Store storefront of the user's account, or `nil` if it is not known.
    ///
    /// `countryCode` is a three-letter code (for example `KOR`, not `KR`). Use it to pick what to sell or show per country,
    /// or send it to your server.
    static func storefront() async -> AppStoreStorefront? {
        guard let extensions else { return nil }
        CallLog.shared.call("storefront")
        let storefront = await extensions.storefront()
        CallLog.shared.value("storefront", storefront.map { "countryCode=\($0.countryCode) storefrontId=\($0.storefrontId)" } ?? "nil")
        return storefront
    }

    /// Opens App Store's sheet where the user enters a subscription offer code.
    ///
    /// iOS 16 and later; on iOS 15 the result is `.featureNotSupported`. `.ok` means the sheet was shown, not that a code was redeemed:
    /// a purchase made with a code arrives through the purchases updated listener (``PurchaseRestore/purchasesDidUpdate(_:)``).
    static func redeemOfferCode() async -> AppStoreResult? {
        guard let extensions, let scene = activeWindowScene() else { return nil }
        return await CallLog.shared.record("presentOfferCodeRedeemSheet") {
            await extensions.presentOfferCodeRedeemSheet(in: scene)
        }
    }

    /// `true` if the user's family can share the product (Family Sharing). It answers for products the store returned in this run.
    static func isFamilyShareable(_ details: ProductDetails) -> Bool {
        extensions?.isFamilyShareable(details) ?? false
    }

    /// `true` if this iOS version hands over promoted purchases (iOS 16.4 and later). See ``PromotedPurchases``.
    static var isPromotedPurchaseSupported: Bool {
        extensions?.isPromotedPurchaseSupported ?? false
    }
}
