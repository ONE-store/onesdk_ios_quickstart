import OneSDK
import SwiftUI

/// Store extensions: what App Store alone has (``AppStoreFeatures``). Each row shows the call it makes.
struct StoreExtensionsScreen: View {
    @ObservedObject private var restore = PurchaseRestore.shared
    @ObservedObject private var query = ProductQuery.shared
    @State private var banner: Text?
    /// The storefront, once ``AppStoreFeatures/storefront()`` has answered.
    @State private var storefront: AppStoreStorefront?

    var body: some View {
        NavigationView {
            List {
                ScreenHeader(title: "Store extensions", file: "AppStoreFeatures.swift")

                Section {
                    CodeBlock(text: "OneSdk.purchase.storeExtensions(AppStoreExtensions.self)")
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } footer: {
                    Text("It returns nil in a build for another store. On Android, OneStoreExtensions gives ONE store's own features (license check, sign-in, update) with the same call.")
                }

                Section {
                    LabeledRow(title: "Can make payments", value: AppStoreFeatures.canMakePayments ? "true" : "false")
                    LabeledRow(title: "Storefront", value: storefront.map { "\($0.countryCode) · \($0.storefrontId)" } ?? "–")
                    LabeledRow(title: "Promoted purchases", value: AppStoreFeatures.isPromotedPurchaseSupported ? "true" : "false")
                } header: {
                    Label("This device", systemImage: "iphone").font(.headline).foregroundColor(.primary).textCase(nil)
                } footer: {
                    Text("canMakePayments is false when Screen Time or device management turns purchases off: hide the buy buttons then. storefront() gives the country of the user's App Store account as a three-letter code. isPromotedPurchaseSupported is true on iOS 16.4 and later; a purchase started on the app's App Store page shows up on the Purchase screen.")
                }

                Section {
                    callRow("Restore purchases", code: "restorePurchases()", icon: "arrow.clockwise") { restore.restore() }
                    callRow("Redeem offer code", code: "presentOfferCodeRedeemSheet(in:)", icon: "ticket") {
                        Task {
                            guard let result = await AppStoreFeatures.redeemOfferCode() else { return }
                            switch result.status {
                            case .ok, .userCanceled: break   // a purchase made with a code arrives through the purchases updated listener
                            case .featureNotSupported: banner = Text("Offer codes need iOS 16 or later.")
                            default: banner = Text("Could not open the offer code sheet: \(result.errorCode ?? "\(result.status)")")
                            }
                        }
                    }
                } header: {
                    Label("Purchases", systemImage: "bag").font(.headline).foregroundColor(.primary).textCase(nil)
                }

                Section {
                    if query.details.isEmpty {
                        Text("No products. Open the Purchase screen first.").foregroundColor(.secondary)
                    }
                    ForEach(query.details, id: \.productId) { details in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(verbatim: details.title).font(.body.weight(.semibold))
                            Code(text: details.productId)
                            LabeledRow(title: "Family Sharing", value: AppStoreFeatures.isFamilyShareable(details) ? "true" : "false")
                                .font(.footnote)
                        }
                        .padding(.vertical, 6)
                    }
                } header: {
                    Label("Per product", systemImage: "shippingbox").font(.headline).foregroundColor(.primary).textCase(nil)
                } footer: {
                    Text("isFamilyShareable(_:) tells whether the user's family can share the product. It answers for products the store returned in this run.")
                }

                Section {
                    let purchases = restore.purchases ?? []
                    if purchases.isEmpty {
                        Text("No purchases. Buy on the Purchase screen first.").foregroundColor(.secondary)
                    }
                    ForEach(purchases, id: \.orderId) { purchase in
                        PurchaseValues(purchase: purchase, title: query.details(of: purchase.productId)?.title) {
                            Task {
                                if let result = await AppStoreFeatures.requestRefund(purchase) {
                                    banner = result.status == .ok
                                        ? Text("Refund requested. If App Store grants it, the purchase comes back as refunded.")
                                        : result.status == .userCanceled ? nil : Text("Refund request failed: \(result.errorCode ?? "\(result.status)")")
                                }
                            }
                        }
                    }
                } header: {
                    Label("Per purchase", systemImage: "doc.text.magnifyingglass").font(.headline).foregroundColor(.primary).textCase(nil)
                } footer: {
                    Text("appAccountToken(of:) and expirationDate(of:) read the purchase; beginRefundRequest(for:in:) opens App Store's refund sheet.")
                }
            }
            .listStyle(.insetGrouped)
            .navigationBarHidden(true)
            .refreshable {
                restore.load()
                storefront = await AppStoreFeatures.storefront()
            }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            if restore.purchases == nil { restore.load() }
            if !query.loaded { query.load() }
        }
        .task { storefront = await AppStoreFeatures.storefront() }
        .banner($banner)
    }

    private func callRow(_ title: LocalizedStringKey, code: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).foregroundColor(.primary)
                    Code(text: code)
                }
                Spacer()
                Image(systemName: icon).foregroundColor(.secondary)
            }
        }
    }
}

/// One purchase with the values App Store keeps on it, and its refund button.
private struct PurchaseValues: View {
    let purchase: PurchaseData
    let title: String?
    let refund: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: title ?? purchase.productId).font(.body.weight(.semibold))
            Code(text: "orderId \(purchase.orderId)")
            LabeledRow(title: "appAccountToken", value: AppStoreFeatures.appAccountToken(of: purchase).map { String($0.uuidString.prefix(8)) + "…" } ?? "–")
                .font(.footnote)
            LabeledRow(title: "Expiration", value: AppStoreFeatures.expirationDate(of: purchase)?.formatted(date: .numeric, time: .shortened) ?? "–")
                .font(.footnote)
            HStack {
                Spacer()
                Button(action: refund) {
                    VStack(spacing: 1) {
                        Text("Request refund")
                        Text(verbatim: "beginRefundRequest(for:in:)").font(.caption2.monospaced())
                    }
                }
                .buttonStyle(.bordered)
                .disabled(purchase.state == .pending || purchase.state == .refunded)
            }
        }
        .padding(.vertical, 6)
    }
}
