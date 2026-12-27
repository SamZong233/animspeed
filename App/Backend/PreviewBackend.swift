import Foundation

/// Simulator / preview backend. No exploit, no SpringBoard — it models the
/// device contract (staged preparation, staged apply) in memory so the whole UI
/// builds and is reviewable without an exploit.
final class PreviewBackend: AnimBackend {
    let name = "Preview"
    let canApply = true

    private(set) var lastApplied: AnimSettings = .stock

    func prepareAccess(progress: @escaping (String) -> Void) async -> AccessState {
        for stage in ["Resolving KASLR slide…", "Kernel read/write up.", "Located SpringBoard."] {
            progress(stage)
            try? await Task.sleep(nanoseconds: 180_000_000)
        }
        return .ready
    }

    func apply(_ settings: AnimSettings, progress: @escaping (String) -> Void) async throws {
        for stage in [
            "Resolving KASLR slide…",
            "Applying settings… (1/3)",
            "Applying settings… (2/3)",
            "Applying settings… (3/3)",
        ] {
            progress(stage)
            try? await Task.sleep(nanoseconds: 150_000_000)
        }
        lastApplied = settings.resolved
    }
}
