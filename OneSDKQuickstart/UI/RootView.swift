import SwiftUI

/// A tab bar moves between Home, three feature screens and the Log. Purchase and Purchases work once the store is connected.
///
/// Launch arguments for screenshots: `-tab purchase|purchases|extensions|log` opens that tab first.
struct RootView: View {
    @ObservedObject private var connection = Connection.shared
    @ObservedObject private var promoted = PromotedPurchases.shared
    @State private var tab = RootView.initialTab

    var body: some View {
        TabView(selection: $tab) {
            HomeScreen(tab: $tab)
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)
            gated { PurchaseScreen() }
                .tabItem { Label("Purchase", systemImage: "bag") }
                .tag(AppTab.purchase)
            gated { PurchaseHistoryScreen() }
                .tabItem { Label("Purchases", systemImage: "list.bullet.rectangle") }
                .tag(AppTab.purchases)
            StoreExtensionsScreen()
                .tabItem { Label("Store extensions", systemImage: "puzzlepiece.extension") }
                .tag(AppTab.extensions)
            LogScreen()
                .tabItem { Label("Log", systemImage: "terminal") }
                .tag(AppTab.log)
        }
        // a purchase the user started on the app's App Store page: show it on the Purchase screen
        .onChange(of: promoted.waiting.count) { count in
            if count > 0 { tab = .purchase }
        }
    }

    /// The screen once connected; before that, a message that points to Home.
    @ViewBuilder
    private func gated<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if connection.state == .connected { content() } else { NotConnectedView() }
    }

    private static var initialTab: AppTab {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "-tab"), index + 1 < arguments.count else { return .home }
        switch arguments[index + 1] {
        case "purchase": return .purchase
        case "purchases": return .purchases
        case "extensions": return .extensions
        case "log": return .log
        default: return .home
        }
    }
}
