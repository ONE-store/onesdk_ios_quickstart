import OneSDK
import SwiftUI

/// Purchase: the products the store returned (``ProductQuery``), grouped by kind. Tapping one opens the Purchase options sheet.
///
/// Above them: a notice if this device cannot pay (``AppStoreFeatures/canMakePayments``), and the products the user asked for
/// on the app's App Store page (``PromotedPurchases``).
struct PurchaseScreen: View {
    @ObservedObject private var query = ProductQuery.shared
    @ObservedObject private var flow = PurchaseFlow.shared
    @ObservedObject private var inventory = Inventory.shared
    @ObservedObject private var promoted = PromotedPurchases.shared
    @State private var selected: ProductDetails?
    @State private var banner: Text?

    var body: some View {
        NavigationView {
            List {
                ScreenHeader(title: "Purchase", file: "PurchaseFlow.swift")

                if let errorCode = query.errorCode {
                    Section { Label { Text("Could not load the products · \(errorCode)") } icon: { Image(systemName: "exclamationmark.triangle") }.foregroundColor(.red) }
                } else if query.loaded, query.details.isEmpty {
                    Section { Text("The store returned no products. Check that the products in Products.swift are registered for this app.").foregroundColor(.secondary) }
                }

                if !AppStoreFeatures.canMakePayments {
                    Section {
                        Label { Text("Purchases are turned off on this device (Screen Time or device management). You can still see and restore what you own.") }
                            icon: { Image(systemName: "hand.raised") }
                            .foregroundColor(.orange)
                    } footer: {
                        Code(text: "canMakePayments → false · AppStoreFeatures.swift")
                    }
                }

                if !promoted.waiting.isEmpty {
                    Section {
                        ForEach(promoted.waiting, id: \.productId) { details in
                            PromotedRow(details: details) { selected = details }
                        }
                        .onDelete { offsets in
                            offsets.map { promoted.waiting[$0].productId }.forEach { promoted.remove(productId: $0) }
                        }
                    } header: {
                        Label("Started on App Store", systemImage: "megaphone").font(.headline).foregroundColor(.primary).textCase(nil)
                    } footer: {
                        Text("The user tapped this product on the app's App Store page. The app buys it with the usual purchase call, now or later. Swipe to drop it. PromotedPurchases.swift")
                    }
                }

                productSection("Coin packs", icon: "bag", products: Products.coinPacks)
                productSection("Character subscriptions", icon: "arrow.triangle.2.circlepath", products: Products.characterSubscriptions)

                Section {
                    Button { flow.manageSubscriptions(nil) } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Manage subscriptions").foregroundColor(.primary)
                                Code(text: "launchManageSubscription(from: scene, subscription: nil)")
                            }
                            Spacer()
                            Image(systemName: "arrow.up.forward.app").foregroundColor(.secondary)
                        }
                    }
                } footer: {
                    Text("Names, descriptions and prices are the ones the store returned (ProductDetails.title, productDescription, formattedPrice), in the store's currency. Consume and acknowledge are on the Purchases screen. The place for server verification is marked in PurchaseFlow.swift.")
                }
            }
            .listStyle(.insetGrouped)
            .navigationBarHidden(true)
            .refreshable { query.load() }
        }
        .navigationViewStyle(.stack)
        .sheet(item: $selected) { details in
            PurchaseOptionsSheet(details: details, subscription: inventory.subscriptions[details.productId])
        }
        .onAppear {
            if !query.loaded { query.load() }
            inventory.refresh()
        }
        .onChange(of: flow.event) { event in
            guard let event else { return }
            banner = text(for: event)
            // a promoted product that was bought (or waits for approval) leaves the "Started on App Store" list
            if case .purchased(let productId) = event { promoted.remove(productId: productId) }
            if case .pending(let productId) = event { promoted.remove(productId: productId) }
            flow.event = nil
        }
        .banner($banner)
    }

    private func productSection(_ title: LocalizedStringKey, icon: String, products: [Product]) -> some View {
        Section {
            ForEach(products, id: \.productId) { product in
                ProductRow(product: product, details: query.details(of: product.productId),
                           subscribed: inventory.subscriptions[product.productId] != nil, loading: !query.loaded,
                           canBuy: AppStoreFeatures.canMakePayments) {
                    selected = query.details(of: product.productId)
                }
            }
        } header: {
            Label(title, systemImage: icon).font(.headline).foregroundColor(.primary).textCase(nil)
        }
    }

    private func text(for event: PurchaseEvent) -> Text {
        switch event {
        case .purchased(let productId):
            return Text("Purchase complete: \(productId)")
        case .pending(let productId):
            return Text("\(productId): waiting for approval. When it is approved, finish it on the Purchases screen.")
        case .failed(let status, let errorCode):
            switch status {
            case .paymentFailed: return Text("The payment failed. Check the payment method. · \(errorCode)")
            case .serviceUnavailable: return Text("The store is not available now. Try again in a moment. · \(errorCode)")
            case .itemAlreadyOwned: return Text("You already own it. Finish it on the Purchases screen. · \(errorCode)")
            case .purchaseNotAllowed: return Text("Purchases are not allowed on this device. · \(errorCode)")
            default: return Text("The purchase failed. · \(errorCode)")
            }
        }
    }
}

/// One product: the store's name, description and price, the product ID, and its kind.
private struct ProductRow: View {
    let product: Product
    let details: ProductDetails?
    let subscribed: Bool
    let loading: Bool
    /// `false` if this device cannot make payments; the row is then shown but cannot be tapped.
    let canBuy: Bool
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: details?.title ?? product.productId).font(.body.weight(.semibold)).foregroundColor(.primary)
                    if let description = details?.productDescription, !description.isEmpty {
                        Text(verbatim: description).font(.footnote).foregroundColor(.secondary)   // the description registered in the store
                    }
                    Code(text: product.productId)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    if let details {
                        Text(verbatim: details.formattedPrice).font(.body.weight(.semibold)).foregroundColor(.accentColor).monospacedDigit()
                    } else if loading {
                        ProgressView()
                    } else {
                        Text("Not in store").font(.caption).foregroundColor(.orange)
                    }
                    if subscribed {
                        Badge(text: "Subscribed", color: .green)
                    } else {
                        Text(product.consumable ? "Consumable" : "Subscription").font(.caption).foregroundColor(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
        }
        .disabled(details == nil || !canBuy)
    }
}

/// A product the user asked for on the app's App Store page: the store's name and price, and a button that opens the Purchase options sheet.
private struct PromotedRow: View {
    let details: ProductDetails
    let buy: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: details.title).font(.body.weight(.semibold))
                Code(text: details.productId)
            }
            Spacer()
            Button(action: buy) { Text("Buy · \(details.formattedPrice)") }
                .buttonStyle(.borderedProminent)
        }
        .padding(.vertical, 4)
    }
}

extension ProductDetails: @retroactive Identifiable {
    public var id: String { productId }
}
