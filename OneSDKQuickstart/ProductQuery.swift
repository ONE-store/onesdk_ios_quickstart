import OneSDK
import SwiftUI

/// Looks up the products of ``Products`` in the store, for the Purchase screen.
///
/// One `queryProductDetails` call per product type. The store returns only the products registered for this app;
/// a missing ID means it is not registered, not approved, or registered with another type.
/// Names and prices come from the store (`title`, `formattedPrice`), in the store's currency: the app makes none of its own.
@MainActor
final class ProductQuery: ObservableObject {
    static let shared = ProductQuery()

    /// `true` while ``load()`` is running.
    @Published private(set) var loading = false
    /// The products the store returned; empty before the first load.
    @Published private(set) var details: [ProductDetails] = []
    /// The error code of a failed query, or `nil`.
    @Published private(set) var errorCode: String?
    /// `true` once ``load()`` has finished at least once.
    @Published private(set) var loaded = false

    /// Queries every product type this sample sells.
    func load() {
        guard !loading else { return }
        loading = true
        errorCode = nil
        Task {
            var found: [ProductDetails] = []
            for type in Products.types {
                let ids = Products.all.filter { $0.type == type }.map(\.productId)
                let result = await CallLog.shared.record("queryProductDetails", "type=\(type) ids=[\(ids.joined(separator: ","))]") {
                    await OneSdk.purchase.queryProductDetails(ids, type: type)
                }
                if result.status == .ok {
                    found += result.productDetails
                } else {
                    errorCode = result.errorCode
                }
            }
            details = found
            loading = false
            loaded = true
        }
    }

    /// The store's details of a product, or `nil` if the store did not return it.
    func details(of productId: String) -> ProductDetails? {
        details.first { $0.productId == productId }
    }
}
