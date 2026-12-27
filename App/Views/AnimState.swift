import SwiftUI

/// Observable store between the SwiftUI views and an `AnimBackend`. Owns the
/// editable settings, the access state, and the apply progress. The views never
/// touch a backend directly; they go through here.
@MainActor
final class AnimState: ObservableObject {
    private let backend: AnimBackend

    @Published var settings: AnimSettings = .stock
    @Published var access: AccessState
    @Published var errorMessage: String?
    /// Non-nil while an apply is in flight; carries the current stage line.
    @Published private(set) var applyProgress: String?
    /// True after the most recent apply succeeded (reset when a new one starts).
    @Published private(set) var lastApplyOK = false

    init(backend: AnimBackend) {
        self.backend = backend
        // Always start idle: applying needs the engine prepared first. A capable
        // backend offers Prepare Access; a gated one stays idle with no button.
        self.access = .idle
    }

    var canApply: Bool { backend.canApply }
    var backendName: String { backend.name }
    var isApplying: Bool { applyProgress != nil }

    private var prepareToken = 0
    private var preparing = false

    /// Run the backend's access preparation, reflecting each progress line as it
    /// arrives. A token and an in-flight flag keep a late line from reverting the
    /// settled final state.
    func prepareAccess() async {
        prepareToken &+= 1
        let token = prepareToken
        preparing = true
        let result = await backend.prepareAccess { [weak self] line in
            Task { @MainActor in
                guard let self, token == self.prepareToken, self.preparing else { return }
                self.access = .preparing(line)
            }
        }
        guard token == prepareToken else { return }
        preparing = false
        access = result
    }

    /// Apply the current settings live, showing each engine stage. Can be run
    /// again after success; a failure surfaces an error (reboot before retrying).
    func apply() async {
        guard access.isReady else {
            errorMessage = AnimBackendError.notReady.localizedDescription
            return
        }
        guard !isApplying else { return }
        lastApplyOK = false
        applyProgress = "Starting…"
        do {
            try await backend.apply(settings) { [weak self] line in
                Task { @MainActor in
                    guard let self, self.isApplying else { return }
                    self.applyProgress = line
                }
            }
            applyProgress = nil
            lastApplyOK = true
        } catch {
            applyProgress = nil
            errorMessage = error.localizedDescription
        }
    }

    /// Drives the Apply button: ready, capable, and not already in flight.
    var canApplyNow: Bool {
        canApply && access.isReady && !isApplying
    }
}
