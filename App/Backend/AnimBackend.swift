import Foundation

// The seam between the SwiftUI views and the live-apply path. The Simulator
// gets `PreviewBackend` (in-memory, no exploit); a profiled device gets
// `DeviceBackend`, which drives the RemoteCall engine. Views only ever see
// this protocol.

/// Where the apply path stands. `preparing` carries a human-readable stage from
/// the RemoteCall engine (KASLR, KRW, locating SpringBoard, …).
enum AccessState: Equatable {
    case idle
    case preparing(String)
    case ready
    case unsupported(String)
    case failed(String)

    var isReady: Bool {
        if case .ready = self { return true }
        return false
    }
}

enum AnimBackendError: LocalizedError {
    case notReady
    case alreadyAppliedThisBoot
    case unsupported(String)
    case applyFailed(String)

    var errorDescription: String? {
        switch self {
        case .notReady:
            return "Access isn't ready yet. Prepare access, then apply."
        case .alreadyAppliedThisBoot:
            return "Already applied this boot. Reboot the device before applying again."
        case .unsupported(let reason):
            return reason
        case .applyFailed(let reason):
            return reason
        }
    }
}

/// One live-apply backend.
protocol AnimBackend: AnyObject {
    /// Short label for the status banner (e.g. "Terminus · iPhone19,2").
    var name: String { get }

    /// Whether this backend can apply to a live SpringBoard at all. The
    /// Simulator preview reports `true`; a device reports `true` only on a
    /// profiled, verified build.
    var canApply: Bool { get }

    /// The RemoteCall engine takes over a SpringBoard thread cleanly once per
    /// boot. Once a successful `apply` has run, this is `true` and further
    /// applies are refused until reboot.
    var hasAppliedThisBoot: Bool { get }

    /// Run KASLR → KRW → locate SpringBoard. Reports each stage through
    /// `progress`. Returns the resulting access state.
    func prepareAccess(progress: @escaping (String) -> Void) async -> AccessState

    /// Apply the (resolved) settings live. Throws `AnimBackendError` if access
    /// isn't ready, the device isn't supported, or the one-apply-per-boot
    /// budget is spent.
    func apply(_ settings: AnimSettings) throws
}
