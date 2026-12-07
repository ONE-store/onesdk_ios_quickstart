import OneSDK
import SwiftUI

/// The app entry point; it prepares purchases when the app starts.
///
/// Order: `setDebugLog` → `configure` → `purchase.configure` (purchases updated listener) → promoted purchase listener → ``Connection/connect()``.
/// `purchase.configure` is required and comes once, at app start, before any purchase call: purchase calls made before it
/// fail with `developerError`. It takes the purchases updated listener (required): renewals, approved Ask to Buy purchases
/// and purchases made outside the app arrive right after launch, and ``PurchaseRestore`` receives them.
/// A second call to `purchase.configure` is ignored.
/// The promoted purchase listener (``PromotedPurchases``) is set right after it, so a purchase started on App Store that launched the app is received.
@main
struct QuickstartApp: App {
    init() {
        #if DEBUG
        OneSdk.setDebugLog(true)   // logs under the subsystem com.onestorecorp.sdk, category OneSDK (Console app or `log stream`)
        #endif
        CallLog.shared.call("configure")   // the Log screen shows the calls this app makes (CallLog.swift); your app does not need these lines
        OneSdk.configure()
        // App Store ignores the public key (StoreKit verifies purchases itself). A cross-platform engine may pass the Android key; it is ignored here.
        CallLog.shared.call("purchase.configure", "listener=PurchaseRestore")
        OneSdk.purchase.configure(PurchaseConfig(publicKey: nil, purchasesUpdatedListener: PurchaseRestore.shared))
        PromotedPurchases.shared.start()
        Connection.shared.connect()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
