import OneSDK
import SwiftUI

/// The Purchase options sheet: quantity and App Store options (``PurchaseOptions``), the code they make, and the buy button.
///
/// If the user already has this subscription, the sheet offers Manage subscription instead of buying it again.
struct PurchaseOptionsSheet: View {
    let details: ProductDetails
    /// The user's purchase of this subscription, or `nil`.
    let subscription: PurchaseData?

    @Environment(\.dismiss) private var dismiss
    @State private var options = PurchaseOptions()
    @State private var showMore = false

    private var isSubscription: Bool { details.type == .subs }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(verbatim: details.title).font(.title2.weight(.semibold))
                            HStack(spacing: 8) {
                                Badge(text: isSubscription ? "Subscription" : "Consumable", color: isSubscription ? .pink : .accentColor)
                                Code(text: details.productId)
                            }
                        }
                        Spacer()
                        Text(verbatim: details.formattedPrice).font(.title3.weight(.semibold)).monospacedDigit()
                    }
                    .padding(.vertical, 4)
                    if let period = details.subscription?.billingPeriod {
                        LabeledRow(title: "Billing period", value: period)
                    }
                }

                if !isSubscription {
                    Section {
                        Stepper(value: $options.quantity, in: 1...10) {
                            HStack {
                                Text("Quantity")
                                Spacer()
                                Text(verbatim: "\(options.quantity)").monospacedDigit().foregroundColor(.secondary)
                            }
                        }
                    } footer: {
                        Text("App Store sells up to 10 of a consumable at a time. Grant the item by PurchaseData.quantity.")
                    }
                }

                Section {
                    DisclosureGroup(isExpanded: $showMore) {
                        Toggle(isOn: $options.sendAppAccountToken) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Send appAccountToken")
                                Text(verbatim: options.appAccountToken.uuidString).font(.caption2.monospaced()).foregroundColor(.secondary)
                            }
                        }
                        Toggle(isOn: $options.simulateAskToBuy) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Simulate Ask to Buy")
                                Text("Sandbox only: the purchase waits for approval").font(.caption).foregroundColor(.secondary)
                            }
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("More options").foregroundColor(.accentColor)
                            Text("appAccountToken · Ask to Buy").font(.caption).foregroundColor(.secondary)
                        }
                    }
                } footer: {
                    Text("appAccountToken ties the purchase to your user and comes back on the purchase. Use one stable UUID per user account.")
                }

                Section {
                    CodeBlock(text: options.code(for: details))
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                Section {
                    if let subscription {
                        Button { PurchaseFlow.shared.manageSubscriptions(subscription) } label: {
                            Label("Subscribed · Manage subscription", systemImage: "arrow.up.forward.app")
                        }
                    }
                    Button {
                        PurchaseFlow.shared.buy(details, with: options)
                        dismiss()
                    } label: {
                        Text(buyTitle).font(.headline).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }
            .navigationTitle("Purchase options")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
            }
        }
    }

    private var buyTitle: LocalizedStringKey {
        if isSubscription { return "Subscribe" }
        let quantity = options.quantity(for: details)
        guard quantity > 1 else { return "Buy" }
        let total = (Decimal(details.priceMicros) / 1_000_000 * Decimal(quantity)).formatted(.currency(code: details.currencyCode))
        return "Buy · \(total)"
    }
}

/// A title and a value on one row.
struct LabeledRow: View {
    let title: LocalizedStringKey
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(verbatim: value).font(.body.monospaced()).foregroundColor(.secondary)
        }
    }
}
