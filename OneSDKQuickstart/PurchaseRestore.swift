import OneSDK
import SwiftUI

/// The result of one `consume` or `acknowledge` from the Purchases screen, shown in a banner.
struct ConfirmResult: Equatable {
    let productId: String
    /// `consume` or `acknowledge`.
    let call: String
    /// The error code if it failed, or `nil` if it succeeded.
    let errorCode: String?
}

/// Reads the purchases the user has, and finishes the ones not yet consumed or acknowledged;
/// also receives purchases completed outside a purchase call.
///
/// - The Purchases screen calls ``load()`` when it opens and on pull to refresh, calls ``confirm(_:)`` and ``restore()``, and draws the state.
/// - ``QuickstartApp`` passes ``shared`` to `purchase.configure` as the purchases updated listener.
///
/// `queryPurchases` returns, per product type:
/// - purchases not yet consumed or acknowledged (paid, or refunded and not yet seen by the app);
/// - active subscriptions.
/// A consumable that is finished does not come back.
///
/// In this sample every purchase is finished here: the Purchase screen only buys, so its purchases show up in this list.
/// Your app runs the same query when it starts, and finishes purchases without the user asking.
@MainActor
final class PurchaseRestore: NSObject, ObservableObject, PurchasesUpdatedListener {
    static let shared = PurchaseRestore()

    /// `true` while ``load()`` is running.
    @Published private(set) var loading = false
    /// The purchases the store returned, of the products this sample sells; `nil` before the first load.
    @Published private(set) var purchases: [PurchaseData]?
    /// The error code of a failed query, or `nil`.
    @Published private(set) var errorCode: String?
    /// The result of the last ``confirm(_:)`` or ``restore()``, for the banner. The screen sets it back to `nil`.
    @Published var result: ConfirmResult?

    /// How many purchases still need `consume` or `acknowledge`.
    var unfinishedCount: Int { (purchases ?? []).filter(Self.needsConfirm).count }

    /// Queries the purchases of every type this sample sells.
    func load() {
        guard !loading else { return }
        loading = true
        errorCode = nil
        Task {
            var found: [PurchaseData] = []
            for type in Products.types {
                let result = await CallLog.shared.record("queryPurchases", "type=\(type)") { await OneSdk.purchase.queryPurchases(type) }
                guard result.status == .ok else {
                    errorCode = result.errorCode
                    loading = false
                    return
                }
                // products this sample does not sell are left out; it cannot know how to finish them
                found += result.purchases.filter { Products.find($0.productId) != nil }
            }
            purchases = found
            loading = false
        }
    }

    /// Consumes or acknowledges one purchase from ``load()`` (by ``Products``), reports the result, then reads the purchases again.
    func confirm(_ purchase: PurchaseData) {
        Task {
            let consume = Products.find(purchase.productId)?.consumable == true
            if let r = await PurchaseFlow.shared.handle(purchase, consume: consume) {
                result = ConfirmResult(productId: purchase.productId, call: consume ? "consume" : "acknowledge",
                                       errorCode: r.status == .ok ? nil : r.errorCode ?? "ONESDK-\(r.status)")
            }
            load()
            Inventory.shared.refresh()   // an acknowledged subscription now shows as subscribed
        }
    }

    /// Restores purchases: asks App Store to sync this Apple Account's transactions, then reads the purchases again.
    ///
    /// App Store may ask the user to sign in, so call it only from a user action (a "Restore purchases" button).
    /// It is App Store's own feature (`AppStoreExtensions`); on Android, `queryPurchases` alone is the restore.
    func restore() {
        Task {
            guard let appStore = AppStoreFeatures.extensions else { return }   // storeExtensions(AppStoreExtensions.self)
            let r = await CallLog.shared.record("restorePurchases") { await appStore.restorePurchases() }
            if r.status != .ok, r.status != .userCanceled {
                result = ConfirmResult(productId: "", call: "restorePurchases", errorCode: r.errorCode ?? "ONESDK-\(r.status)")
            }
            load()
            Inventory.shared.refresh()
        }
    }

    /// Tells whether a purchase still needs work: a paid purchase not yet consumed or acknowledged.
    ///
    /// A pending purchase needs nothing yet; a refunded one is finished by the SDK after the app sees it.
    static func needsConfirm(_ purchase: PurchaseData) -> Bool {
        purchase.state == .purchased && !purchase.isConfirmed
    }

    // MARK: PurchasesUpdatedListener

    /// Receives purchases completed outside a purchase call: an Ask to Buy purchase that was approved, a renewal,
    /// a purchase made on another device or in the App Store app (offer codes), and refunds (`.refunded`).
    ///
    /// The result of the buy button never comes here; it arrives only as the purchase call's result.
    /// This sample does not finish them here: they show up in ``load()``, so it loads again if the list was shown.
    /// Your app grants the item and calls ``PurchaseFlow/handle(_:consume:)`` here, and takes the item back for `.refunded`.
    func purchasesDidUpdate(_ result: PurchasesResult) {
        CallLog.shared.event("purchasesDidUpdate", result)
        if result.status == .ok, purchases != nil { load() }
        Inventory.shared.refresh()
    }
}
