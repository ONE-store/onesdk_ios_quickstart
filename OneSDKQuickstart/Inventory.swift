import OneSDK
import SwiftUI

/// The subscriptions the user has, as `queryPurchases` last returned them.
///
/// - ``refresh()`` fills it.
/// - The Purchase screen reads it for the "Subscribed" tag and the Manage subscription button.
///
/// Nothing is saved: the store is the source of truth, and ``refresh()`` reads it again.
@MainActor
final class Inventory: ObservableObject {
    static let shared = Inventory()

    /// Active character subscriptions by product ID, finished (acknowledged) ones only.
    /// An unfinished one is finished on the Purchases screen first.
    @Published private(set) var subscriptions: [String: PurchaseData] = [:]

    /// Reads the active subscriptions again, so the screens match the store.
    ///
    /// The Purchase screen calls it when it opens and after a purchase; the Purchases screen after it finishes one.
    func refresh() {
        Task {
            let result = await OneSdk.purchase.queryPurchases(.subs)
            guard result.status == .ok else { return }   // keep what is shown; the next refresh tries again
            subscriptions = Dictionary(
                result.purchases.filter { $0.state == .purchased && $0.isConfirmed }.map { ($0.productId, $0) },
                uniquingKeysWith: { first, _ in first })
        }
    }
}
