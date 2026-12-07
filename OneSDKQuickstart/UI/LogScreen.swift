import SwiftUI

/// The filter chips at the top of the Log screen.
enum LogFilter: CaseIterable {
    /// Every line. Canceled lines show only here.
    case all
    /// Start lines only.
    case calls
    /// End lines that succeeded.
    case success
    /// End lines that failed.
    case failure
    /// What is not finished yet: pending purchases, and results that need the user to act in the store.
    case pending

    var title: LocalizedStringKey {
        switch self {
        case .all: return "All"
        case .calls: return "Calls"
        case .success: return "Success"
        case .failure: return "Failure"
        case .pending: return "Pending"
        }
    }

    func shows(_ kind: LogKind) -> Bool {
        switch self {
        case .all: return true
        case .calls: return kind == .call
        case .success: return kind == .ok
        case .failure: return kind == .fail
        case .pending: return kind == .pending || kind == .action
        }
    }
}

/// Log: the SDK calls this app made and the purchase updates it received (``CallLog``), in order of time.
///
/// - Each line has its time to the millisecond, a badge for its kind (CALL, OK, FAIL, …) and the call with its arguments or result.
/// - The chips filter by kind; the buttons in the header share the lines on view (the system share sheet) and clear the log.
/// - While the bottom of the list is on view, new lines scroll into view; if the user has scrolled up to read, the list stays put.
/// - Opening the tab shows the newest lines.
struct LogScreen: View {
    @ObservedObject private var log = CallLog.shared
    @State private var filter = LogFilter.all
    /// `true` while the end of the list is on view, so new lines are followed.
    @State private var atBottom = true
    @State private var banner: Text?
    /// The text handed to the share sheet; setting it opens the sheet.
    @State private var shared: SharedLog?

    private static let bottomId = "bottom"

    private var lines: [LogLine] { log.lines.filter { filter.shows($0.kind) } }

    var body: some View {
        let lines = lines
        VStack(spacing: 0) {
            header(lines)
            chips
            Divider()
            if lines.isEmpty {
                empty
            } else {
                list(lines)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .banner($banner)
        .sheet(item: $shared) { log in
            if #available(iOS 16.0, *) {
                ShareSheet(text: log.text).ignoresSafeArea().presentationDetents([.medium, .large])
            } else {
                ShareSheet(text: log.text).ignoresSafeArea()
            }
        }
    }

    private func header(_ lines: [LogLine]) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Log").font(.largeTitle.weight(.bold))
                HStack(spacing: 6) {
                    Text(verbatim: "CallLog.swift")
                    // a call makes two lines (start and end), so this is the number of lines on view, not of calls
                    Text("· \(lines.count) lines")
                }
                .font(.footnote.monospaced()).foregroundColor(.secondary)
            }
            Spacer()
            Button {
                shared = SharedLog(text: lines.map(\.text).joined(separator: "\n"))
            } label: {
                Image(systemName: "square.and.arrow.up")
            }
            .accessibilityLabel(Text("Share log"))
            .disabled(lines.isEmpty)
            Button(role: .destructive) {
                log.clear()
                banner = Text("Log cleared")
            } label: {
                Image(systemName: "trash")
            }
            .accessibilityLabel(Text("Clear log"))
            .disabled(log.lines.isEmpty)
            .padding(.leading, 12)
        }
        .padding(.horizontal, 20).padding(.top, 16).padding(.bottom, 8)
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(LogFilter.allCases, id: \.self) { item in
                    Button { filter = item } label: {
                        Text(item.title).font(.footnote.weight(.semibold))
                            .foregroundColor(filter == item ? .white : .primary)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Capsule().fill(filter == item ? Color.accentColor : Color(.tertiarySystemFill)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 8)
    }

    private func list(_ lines: [LogLine]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(lines) { line in
                        LogRow(line: line)
                        Divider().padding(.leading, 16)
                    }
                    // the end of the list: on view means the user is reading the newest lines
                    Color.clear.frame(height: 1).id(Self.bottomId)
                        .onAppear { atBottom = true }
                        .onDisappear { atBottom = false }
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .overlay(alignment: .bottomTrailing) {
                if !atBottom {
                    Button { withAnimation { proxy.scrollTo(Self.bottomId, anchor: .bottom) } } label: {
                        Image(systemName: "arrow.down").font(.body.weight(.semibold))
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(Color(.systemBackground)).shadow(radius: 3, y: 1))
                    }
                    .accessibilityLabel(Text("To the bottom"))
                    .padding(16)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.easeOut(duration: 0.15), value: atBottom)
            .onAppear { proxy.scrollTo(Self.bottomId, anchor: .bottom) }
            .onChange(of: log.lines.last?.id) { _ in
                // follow new lines only if the bottom was on view; a filter change does not come here
                if atBottom { proxy.scrollTo(Self.bottomId, anchor: .bottom) }
            }
        }
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image(systemName: "terminal").font(.largeTitle).foregroundColor(.secondary)
            if log.lines.isEmpty {
                Text("No records yet").font(.headline)
                Text("Look up products, buy, or finish a purchase, and the calls and their results pile up here to the millisecond.")
                    .font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)
            } else {
                Text("No lines match this filter").font(.headline)
                Text("Pick another filter from the chips above").font(.subheadline).foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The lines to share, as one text: a line of the log per line, as ``LogLine/text`` writes it.
private struct SharedLog: Identifiable {
    let id = UUID()
    let text: String
}

/// The system share sheet (`UIActivityViewController`) for a text: copy, AirDrop, Mail, Notes, save to Files and so on.
///
/// SwiftUI's `ShareLink` needs iOS 16, and this sample runs on iOS 15, so the sheet is wrapped here.
private struct ShareSheet: UIViewControllerRepresentable {
    let text: String

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [text], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// One log line: time, kind badge, and the call with its arguments or result.
private struct LogRow: View {
    let line: LogLine

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: CallLog.timeFormatter.string(from: line.time))
                .font(.caption2.monospaced()).foregroundColor(.secondary)
            Text(verbatim: badge).font(.caption2.monospaced().weight(.bold)).foregroundColor(color)
                .frame(width: 44, alignment: .leading)
            Text(verbatim: line.body).font(.caption.monospaced())
                .foregroundColor(line.kind == .fail ? .red : .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        }
        .padding(.horizontal, 16).padding(.vertical, 7)
    }

    /// The kind, shortened to fit the badge column.
    private var badge: String {
        switch line.kind {
        case .pending: return "PEND"
        case .canceled: return "CANCEL"
        case .action: return "ACT"
        default: return line.kind.rawValue
        }
    }

    private var color: Color {
        switch line.kind {
        case .call: return .secondary
        case .ok: return .green
        case .fail: return .red
        case .pending, .action: return .orange
        case .canceled: return .gray
        }
    }
}
