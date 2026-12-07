import OneSDK
import UIKit

/// A purchase result that ``PurchaseFlow`` reports to the Purchase screen, which shows it in a banner.
enum PurchaseEvent: Equatable {
    /// The payment completed. The purchase is not consumed or acknowledged yet; the Purchases screen does that (``PurchaseRestore``).
    case purchased(productId: String)
    /// The payment waits for approval (Ask to Buy) or extra authentication. When it completes,
    /// the purchase arrives through the purchases updated listener (``PurchaseRestore/purchasesDidUpdate(_:)``).
    case pending(productId: String)
    /// The purchase failed. The screen picks its message from `status` and always shows `errorCode`, for support inquiries.
    case failed(status: PurchaseStatus, errorCode: String)
}

/// Buys a product, and consumes or acknowledges a purchase: the purchase flow of this sample.
///
/// - The Purchase screen calls ``buy(_:with:)`` (Purchase options sheet) and ``manageSubscriptions(_:)``.
///   It only buys: the result reaches the screen through ``event`` as "purchase complete", and the purchase stays unfinished.
/// - The Purchases screen consumes or acknowledges each purchase with ``handle(_:consume:)`` (``PurchaseRestore/confirm(_:)``).
///   In your app the order is always: verify on your server → grant the item → `consume` or `acknowledge`.
///
/// This sample keeps buying and finishing apart so each step can be seen on its own. Your app calls ``handle(_:consume:)``
/// right after a purchase succeeds: App Store does not refund an unfinished purchase, but it hands it to the app again at every launch
/// (`queryPurchases` and the purchases updated listener) until it is finished.
@MainActor
final class PurchaseFlow: ObservableObject {
    static let shared = PurchaseFlow()

    /// The last purchase result, for the Purchase screen's banner. The screen sets it back to `nil` when the banner goes.
    @Published var event: PurchaseEvent?

    /// Buys a product with the options from the sheet (quantity, appAccountToken, Ask to Buy).
    ///
    /// The store's payment sheet opens over the given window scene (Android passes the Activity here).
    func buy(_ details: ProductDetails, with options: PurchaseOptions) {
        guard let scene = activeWindowScene() else { return }
        Task {
            let params = options.params(for: details)
            let result = await CallLog.shared.record("purchase", "productId=\(details.productId) quantity=\(params.quantity)") {
                await OneSdk.purchase.purchase(params, from: scene)
            }
            switch result.status {
            case .ok:
                guard let purchase = result.purchase else { return }
                event = purchase.state == .pending ? .pending(productId: purchase.productId) : .purchased(productId: purchase.productId)
                Inventory.shared.refresh()
            case .userCanceled, .purchaseInProgress:
                break   // the user closed the sheet, or tapped twice
            default:
                // .itemAlreadyOwned: an unfinished purchase of it remains; the Purchases screen finds and finishes it
                event = .failed(status: result.status, errorCode: result.errorCode ?? "ONESDK-\(result.status)")
            }
        }
    }

    /// Opens App Store's subscription management sheet.
    ///
    /// One call for every store: on Android the same call opens ONE store's or Google Play's screen.
    /// Pass a subscription's purchase to open its subscription group (iOS 17 and later), or `nil` for the list of the user's subscriptions.
    /// It reports no result.
    func manageSubscriptions(_ subscription: PurchaseData?) {
        guard let scene = activeWindowScene() else { return }
        CallLog.shared.call("launchManageSubscription", "subscription=\(subscription?.productId ?? "nil")")
        OneSdk.purchase.launchManageSubscription(from: scene, subscription: subscription)
    }

    /// Handles one purchase by its state: consumes or acknowledges a paid one, leaves the rest alone.
    ///
    /// - Parameters:
    ///   - purchase: a purchase from a purchase call, the purchases updated listener or `queryPurchases`.
    ///   - consume: `true` to consume (the product can be bought again), `false` to acknowledge (the user keeps owning it).
    ///     By default a consumable is consumed. Consuming a subscription fails with `.developerError`.
    /// - Returns: the result of `consume` or `acknowledge`; `nil` if neither was called (pending, refunded, or already finished).
    @discardableResult
    func handle(_ purchase: PurchaseData, consume: Bool? = nil) async -> PurchaseResult? {
        guard purchase.state == .purchased, !purchase.isConfirmed else {
            return nil   // .pending (not paid yet), .refunded (take the item back; the SDK finishes it), or already finished: grant nothing
        }
        // 1. Verify on your server: send purchase.signature (a JWS signed by Apple) or purchase.orderId (the transaction ID)
        //    to your server and check it with the App Store Server API. Go on only if it passes.
        // 2. Grant the item: add coins by purchase.quantity, or unlock the character. Grant it once per purchase.orderId;
        //    the same purchase can arrive again (purchase call, listener and queryPurchases).
        // This sample has no server and no items, so it skips both steps. Do not skip them in your app.
        let consume = consume ?? (Products.find(purchase.productId)?.consumable == true)
        // if the call fails, the purchase stays unfinished and the Purchases screen finds it again
        return await CallLog.shared.record(consume ? "consume" : "acknowledge", "productId=\(purchase.productId) orderId=\(purchase.orderId)") {
            consume ? await OneSdk.purchase.consume(purchase) : await OneSdk.purchase.acknowledge(purchase)
        }
    }
}

/// The window scene in the foreground; the store's sheets open over it.
@MainActor
func activeWindowScene() -> UIWindowScene? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    return scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
}
