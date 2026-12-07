import OneSDK
import SwiftUI

/// Home: the connection card (``Connection``) and the features, each with the file that holds its SDK calls.
struct HomeScreen: View {
    @Binding var tab: AppTab
    @ObservedObject private var connection = Connection.shared

    var body: some View {
        NavigationView {
            List {
                HStack(alignment: .firstTextBaseline) {
                    Text("ONEsdk Quickstart").font(.title.weight(.bold))
                    Spacer()
                    StoreBadge()
                }
                .padding(.top, 8)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))

                Section { connectionCard }

                Section {
                    feature(.purchase, icon: "bag", color: .accentColor, title: "Purchase",
                            detail: "Products · buy · purchase options", file: "PurchaseFlow.swift", enabled: connected)
                    feature(.purchases, icon: "list.bullet.rectangle", color: .gray, title: "Purchases",
                            detail: "Owned purchases · consume · acknowledge · restore", file: "PurchaseRestore.swift", enabled: connected)
                    feature(.extensions, icon: "puzzlepiece.extension", color: .pink, title: "Store extensions",
                            detail: "App Store · refund request · offer code · storefront · Family Sharing", file: "AppStoreFeatures.swift", enabled: true)
                } header: {
                    Text(connected ? "Features" : "Features — available once connected")
                } footer: {
                    Text(verbatim: "ONEsdk \(OneSdk.sdkVersion) · \(OneSdk.buildFlavor)")
                        .frame(maxWidth: .infinity).padding(.top, 24)
                }
            }
            .listStyle(.insetGrouped)
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
    }

    private var connected: Bool { connection.state == .connected }

    @ViewBuilder
    private var connectionCard: some View {
        switch connection.state {
        case .connecting:
            HStack(spacing: 14) {
                ProgressView().frame(width: 44, height: 44)
                Text("Connecting to App Store").font(.headline)
            }
            .padding(.vertical, 6)
        case .connected:
            HStack(alignment: .top, spacing: 14) {
                RoundIcon(systemName: "checkmark")
                VStack(alignment: .leading, spacing: 4) {
                    Text("Connected to App Store").font(.headline)
                    Text("Ready to take payments").font(.subheadline)
                    Code(text: "connect() → ok · Connection.swift")
                }
            }
            .padding(.vertical, 6)
        case .failed(_, let errorCode):
            HStack(alignment: .top, spacing: 14) {
                RoundIcon(systemName: "exclamationmark.triangle", color: .red)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Cannot connect to App Store").font(.headline)
                    Text("Try again in a moment").font(.subheadline)
                    Code(text: errorCode)
                    Button("Reconnect") { connection.connect() }.buttonStyle(.bordered)
                }
            }
            .padding(.vertical, 6)
        }
    }

    private func feature(_ target: AppTab, icon: String, color: Color, title: LocalizedStringKey, detail: LocalizedStringKey,
                         file: String, enabled: Bool) -> some View {
        Button { tab = target } label: {
            HStack(spacing: 14) {
                RoundIcon(systemName: icon, color: color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline).foregroundColor(.primary)
                    Text(detail).font(.subheadline).foregroundColor(.secondary)
                    Code(text: file)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundColor(Color(.tertiaryLabel))
            }
            .padding(.vertical, 4)
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
    }
}
