import Foundation

// The seam between the SwiftUI views and the live-apply path. The Simulator
// gets `PreviewBackend` (in-memory, no exploit); a profiled device gets
// `DeviceBackend`, which drives the vendored Fluidity/Terminus RemoteCall
// engine. Views only ever see this protocol.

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
    case unsupported(String)
    case applyFailed(String)

    var errorDescription: String? {
        switch self {
        case .notReady:
            return "Access isn't ready yet. Prepare access, then apply."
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
    /// Simulator preview reports `true`; a device reports `true` only on an
    /// exact, supported machine/build (`FluidityIsSupportedDevice()`).
    var canApply: Bool { get }

    /// Confirm the target and get ready. On a device this validates the exact
    /// machine/build against the engine's profile; the heavy KASLR + exploit run
    /// happens in `apply`. Reports stages through `progress`.
    func prepareAccess(progress: @escaping (String) -> Void) async -> AccessState

    /// Apply the settings live through RemoteCall, reporting each stage (KASLR,
    /// exploit, applying) through `progress`. May be called again after a
    /// successful apply; throws `AnimBackendError` on failure (reboot before
    /// retrying a failed apply).
    func apply(_ settings: AnimSettings, progress: @escaping (String) -> Void) async throws
}
