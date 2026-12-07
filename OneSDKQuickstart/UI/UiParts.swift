import SwiftUI

/// The tabs of ``RootView``.
enum AppTab: Hashable {
    case home, purchase, purchases, extensions, log
}

/// The title block at the top of every screen: the screen name, the feature file that holds its SDK calls, and the store badge.
struct ScreenHeader: View {
    let title: LocalizedStringKey
    let file: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.largeTitle.weight(.bold))
                Text(verbatim: file).font(.footnote.monospaced()).foregroundColor(.secondary)
            }
            Spacer()
            StoreBadge()
        }
        .padding(.top, 8)
        .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4))
        .listRowBackground(Color.clear)
    }
}

/// The store this build sells through. App Store is the only store on iOS; the badge is here so the screens read like the Android sample's.
struct StoreBadge: View {
    var body: some View {
        Text("App Store").font(.caption.weight(.semibold)).foregroundColor(.accentColor)
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background(Capsule().fill(Color.accentColor.opacity(0.12)))
    }
}

/// A small state badge, for example "Not finished" or "Subscribed".
struct Badge: View {
    let text: LocalizedStringKey
    var color: Color = .accentColor

    var body: some View {
        Text(text).font(.caption.weight(.semibold)).foregroundColor(color)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(color.opacity(0.12)))
    }
}

/// Code shown as it is, in a monospaced font.
struct Code: View {
    let text: String

    var body: some View {
        Text(verbatim: text).font(.footnote.monospaced()).foregroundColor(.secondary)
    }
}

/// A code block with a tinted background, for example the `PurchaseParams` preview.
struct CodeBlock: View {
    let text: String

    var body: some View {
        Text(verbatim: text).font(.caption.monospaced()).foregroundColor(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(.tertiarySystemFill)))
            .textSelection(.enabled)
    }
}

/// A round icon, as on the Home screen's feature rows.
struct RoundIcon: View {
    let systemName: String
    var color: Color = .accentColor

    var body: some View {
        Image(systemName: systemName).font(.title3).foregroundColor(color)
            .frame(width: 44, height: 44)
            .background(Circle().fill(color.opacity(0.14)))
    }
}

/// The message a screen shows before the store is connected.
struct NotConnectedView: View {
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "bolt.horizontal.circle").font(.largeTitle).foregroundColor(.secondary)
            Text("Connect to the store first").font(.headline)
            Text("The Home screen shows the connection.").font(.subheadline).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// A short message at the bottom of the screen that goes away by itself (Android shows a snackbar here).
struct Banner: ViewModifier {
    @Binding var message: Text?

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let message {
                message.font(.subheadline).foregroundColor(.white).multilineTextAlignment(.leading)
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.black.opacity(0.85)))
                    .padding(.horizontal, 16).padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .onTapGesture { self.message = nil }
                    .task {
                        try? await Task.sleep(nanoseconds: 4_000_000_000)
                        withAnimation { self.message = nil }
                    }
            }
        }
        .animation(.easeOut(duration: 0.2), value: message == nil)
    }
}

extension View {
    /// Shows ``Banner`` while `message` is not `nil`.
    func banner(_ message: Binding<Text?>) -> some View {
        modifier(Banner(message: message))
    }
}
