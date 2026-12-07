import OneSDK
import SwiftUI

/// Purchases: what `queryPurchases` returns (``PurchaseRestore``), with a badge and the one call each purchase still needs.
struct PurchaseHistoryScreen: View {
    @ObservedObject private var restore = PurchaseRestore.shared
    @ObservedObject private var query = ProductQuery.shared
    @State private var banner: Text?

    var body: some View {
        NavigationView {
            List {
                ScreenHeader(title: "Purchases", file: "PurchaseRestore.swift")

                Section {
                    Text("The purchases the store returns for this Apple Account (queryPurchases): purchases not yet consumed or acknowledged, and active subscriptions. Finish the ones with work left.")
                        .font(.subheadline).foregroundColor(.secondary)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 8, trailing: 4))
                }

                if let errorCode = restore.errorCode {
                    Section { Label { Text("Could not read the purchases · \(errorCode)") } icon: { Image(systemName: "exclamationmark.triangle") }.foregroundColor(.red) }
                }

                if let purchases = restore.purchases {
                    Section {
                        if purchases.isEmpty {
                            Text("No purchases").foregroundColor(.secondary)
                        }
                        ForEach(purchases, id: \.orderId) { purchase in
                            PurchaseCard(purchase: purchase, title: query.details(of: purchase.productId)?.title) {
                                restore.confirm(purchase)
                            }
                        }
                    } header: {
                        HStack {
                            if restore.unfinishedCount > 0 {
                                Text("Purchases: \(purchases.count) · \(restore.unfinishedCount) to finish")
                            } else {
                                Text("Purchases: \(purchases.count)")
                            }
                            Spacer()
                            Text(verbatim: "queryPurchases → ok").font(.caption.monospaced())
                        }
                        .textCase(nil)
                    }
                } else if restore.loading {
                    Section { HStack { Spacer(); ProgressView(); Spacer() } }
                }

                Section {
                    Button { restore.restore() } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Restore purchases").foregroundColor(.primary)
                                Code(text: "storeExtensions(AppStoreExtensions.self)?.restorePurchases()")
                            }
                            Spacer()
                            Image(systemName: "arrow.clockwise").foregroundColor(.secondary)
                        }
                    }
                } footer: {
                    Text("App Store may ask the user to sign in, so restore only when the user taps a button. Then read the purchases again with queryPurchases.")
                }
            }
            .listStyle(.insetGrouped)
            .navigationBarHidden(true)
            .refreshable { restore.load() }
        }
        .navigationViewStyle(.stack)
        .onAppear {
            restore.load()
            if !query.loaded { query.load() }
        }
        .onChange(of: restore.result) { result in
            guard let result else { return }
            if let errorCode = result.errorCode {
                banner = Text("\(result.call) failed: \(errorCode)")
            } else {
                banner = Text("\(result.call) done: \(result.productId)")
            }
            restore.result = nil
        }
        .banner($banner)
    }
}

/// One purchase: name, product ID, a badge for its state, a note, and the call it still needs.
private struct PurchaseCard: View {
    let purchase: PurchaseData
    let title: String?
    let confirm: () -> Void

    private var consumable: Bool { Products.find(purchase.productId)?.consumable == true }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title ?? purchase.productId).font(.body.weight(.semibold))
            Code(text: purchase.productId)
            state
            if PurchaseRestore.needsConfirm(purchase) {
                HStack {
                    Spacer()
                    Button(action: confirm) {
                        Text(verbatim: consumable ? "consume" : "acknowledge").font(.body.weight(.semibold)).padding(.horizontal, 8)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(consumable ? .accentColor : .indigo)
                }
            }
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private var state: some View {
        switch purchase.state {
        case .pending:
            Badge(text: "Waiting for approval", color: .orange)
            Text("When it is approved, it comes back through the purchases updated listener.").font(.footnote).foregroundColor(.secondary)
        case .refunded:
            Badge(text: "Refunded", color: .red)
            Text("Take the item back. The SDK finishes this purchase once the app has seen it.").font(.footnote).foregroundColor(.secondary)
        default:
            if !purchase.isConfirmed {
                Badge(text: "Not finished", color: .red)
                Text("It comes back at every launch until you consume or acknowledge it.").font(.footnote).foregroundColor(.red)
            } else {
                Badge(text: "Subscribed", color: .green)
                if let date = AppStoreFeatures.expirationDate(of: purchase) {
                    Text(purchase.isAutoRenewing ? "Renews \(date.formatted(date: .abbreviated, time: .shortened))"
                                                 : "Ends \(date.formatted(date: .abbreviated, time: .shortened)) · auto-renew off")
                        .font(.footnote).foregroundColor(.secondary)
                }
            }
        }
    }
}
