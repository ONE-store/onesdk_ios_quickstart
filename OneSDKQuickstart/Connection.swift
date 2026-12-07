import OneSDK
import SwiftUI

/// The state of the store connection, drawn by the connection card on the Home screen.
enum ConnectionState: Equatable {
    /// ``Connection/connect()`` is waiting for the store.
    case connecting
    /// The store can be used. The Home screen enables Purchase and Purchases.
    case connected
    /// The connection failed. The Home screen shows the error code and a Reconnect button.
    case failed(status: PurchaseStatus, errorCode: String)
}

/// Connects to the store.
///
/// - ``QuickstartApp`` calls ``connect()`` once after `configure`.
/// - The Home screen draws ``state`` and calls ``connect()`` again from the connection card.
///
/// `connect` is optional: every purchase call works without it, and App Store has no connection step, so it returns `.ok` at once.
/// This sample calls it anyway so the same code runs on Android, where it connects to the store before the shop is shown.
///
/// `CallLog.shared.record` around the SDK call, here and in the other feature files, only writes the call to the Log screen;
/// it returns the SDK's result unchanged. Your app calls the SDK directly.
@MainActor
final class Connection: ObservableObject {
    static let shared = Connection()

    /// The connection state the Home screen draws.
    @Published private(set) var state: ConnectionState = .connecting

    /// Connects to the store and updates ``state`` with the result.
    func connect() {
        state = .connecting
        Task {
            let result = await CallLog.shared.record("connect") { await OneSdk.purchase.connect() }
            state = result.status == .ok
                ? .connected
                : .failed(status: result.status, errorCode: result.errorCode ?? "ONESDK-\(result.status)")
        }
    }
}
