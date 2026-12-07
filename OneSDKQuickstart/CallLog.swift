import Foundation
import OneSDK

/// The kind of a log line; the Log screen draws it as the badge in front of the line.
enum LogKind: String {
    /// A call started.
    case call = "CALL"
    /// The call, or a purchase update, ended with `.ok`.
    case ok = "OK"
    /// It ended with an error status.
    case fail = "FAIL"
    /// It ended with `.ok`, but the purchase still waits for approval (`PurchaseState.pending`).
    case pending = "PENDING"
    /// The user closed the store's sheet (`.userCanceled`).
    case canceled = "CANCELED"
    /// The user has something to do in the store first (`.storeActionRequired`).
    case action = "ACTION"
}

/// One line of the log.
struct LogLine: Identifiable, Equatable {
    let id: Int
    let time: Date
    let kind: LogKind
    /// What follows the kind: the call's name, then its arguments (start line) or its result (end line).
    let body: String

    /// The whole line as it is shared: time, kind and body.
    @MainActor var text: String { "\(CallLog.timeFormatter.string(from: time)) \(kind.rawValue) \(body)" }
}

/// What every SDK result has in common, so ``CallLog`` can write its end line.
protocol LoggedResult {
    var status: PurchaseStatus { get }
    var errorCode: String? { get }
    var message: String? { get }
    /// What a successful result holds, in a few words (for example `3 items`), or `nil`.
    var logSummary: String? { get }
    /// `true` if the result is `.ok` but the purchase is not paid yet.
    var isPending: Bool { get }
}

extension LoggedResult {
    var isPending: Bool { false }
}

extension PurchaseResult: LoggedResult {
    var logSummary: String? { purchase.map { "\($0.productId) \($0.state) orderId=\($0.orderId)" } }
    var isPending: Bool { purchase?.state == .pending }
}

extension PurchasesResult: LoggedResult {
    var logSummary: String? { "\(purchases.count) items" }
}

extension ProductDetailsResult: LoggedResult {
    var logSummary: String? { "\(productDetails.count) items" }
}

extension AppStoreResult: LoggedResult {
    var logSummary: String? { nil }
}

/// The record of the SDK calls this app made, for the Log screen. It is not SDK code, and your app does not need it.
///
/// - The feature files wrap each SDK call in ``record(_:_:_:)``, which adds a start line (`CALL name arguments`) and
///   an end line (`OK`, `FAIL`, … `name result (time)`). Calls that report no result add a start line with ``call(_:_:)``.
/// - ``PurchaseRestore`` adds a line for each purchase update with ``event(_:_:)``.
/// - ``AppStoreFeatures`` and ``PromotedPurchases`` add a line for a value that is not a result object with ``value(_:_:)``.
/// - The Log screen draws ``lines`` and calls ``clear()``.
///
/// It holds what the app passed and what the SDK returned, never the purchase token or the signature.
/// The SDK's own log is not here: read it in the Console app (``QuickstartApp`` turns it on in Debug builds).
@MainActor
final class CallLog: ObservableObject {
    static let shared = CallLog()

    /// The lines, oldest first.
    @Published private(set) var lines: [LogLine] = []

    /// The most lines kept; the oldest go first.
    private static let capacity = 1_000
    private var nextId = 0

    /// Runs one SDK call and logs its start and its end.
    ///
    /// - Parameters:
    ///   - name: the call's name, for example `queryPurchases`.
    ///   - arguments: the arguments worth reading, for example `type=inapp`.
    ///   - call: the SDK call.
    /// - Returns: the SDK's result, unchanged.
    func record<Result: LoggedResult>(_ name: String, _ arguments: String = "", _ call: @MainActor () async -> Result) async -> Result {
        self.call(name, arguments)
        let start = Date()
        let result = await call()
        let milliseconds = Int(Date().timeIntervalSince(start) * 1_000)
        add(Self.kind(of: result), "\(name) \(Self.summary(of: result)) (\(milliseconds)ms)")
        return result
    }

    /// Logs the start of a call that reports no result, for example `launchManageSubscription`.
    func call(_ name: String, _ arguments: String = "") {
        add(.call, arguments.isEmpty ? name : "\(name) \(arguments)")
    }

    /// Logs something the SDK told the app outside a call: a purchase update.
    func event(_ name: String, _ result: LoggedResult) {
        add(Self.kind(of: result), "\(name) \(Self.summary(of: result))")
    }

    /// Logs a value the SDK gave that is not a result object, for example the storefront or a promoted purchase.
    func value(_ name: String, _ value: String) {
        add(.ok, "\(name) \(value)")
    }

    /// Removes every line.
    func clear() {
        lines = []
    }

    private func add(_ kind: LogKind, _ body: String) {
        nextId += 1
        lines.append(LogLine(id: nextId, time: Date(), kind: kind, body: body))
        if lines.count > Self.capacity { lines.removeFirst(lines.count - Self.capacity) }
    }

    private static func kind(of result: LoggedResult) -> LogKind {
        switch result.status {
        case .ok: return result.isPending ? .pending : .ok
        case .userCanceled: return .canceled
        case .storeActionRequired: return .action
        default: return .fail
        }
    }

    /// The result in a few words: what it holds if it succeeded, or else the error code and the SDK's message.
    private static func summary(of result: LoggedResult) -> String {
        if result.status == .ok { return result.logSummary ?? "ok" }
        return [result.errorCode ?? "\(result.status)", result.message].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
    }

    /// The time of a line, to the millisecond.
    static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()
}
