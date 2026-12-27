import Foundation

/// Device backend. Drives the vendored Fluidity/Terminus RemoteCall engine
/// (`Engine/`) to apply SpringBoard animation speed live. The engine admits only
/// exact, verified machine/build profiles (iOS 27.0–27.2.1) through
/// `FluidityIsSupportedDevice()`; anything else fails closed. Each apply runs
/// KASLR → the kernel exploit → RemoteCall. See `Engine/VENDORED.md`.
final class DeviceBackend: AnimBackend {
    let machine: String
    let build: String
    let isTerminusEra: Bool

    /// iOS 27 carries build major 24 (26.x is 23). Below that is the DarkSword
    /// wave and out of scope here.
    private static let terminusBuildMajor = 24

    init(machine: String, build: String) {
        self.machine = machine
        self.build = build
        self.isTerminusEra = (DeviceBackend.buildMajor(build) ?? 0) >= DeviceBackend.terminusBuildMajor
    }

    private static func buildMajor(_ build: String) -> Int? {
        Int(build.prefix { $0.isNumber })
    }

    var name: String {
        canApply ? "Terminus · \(machine)" : "Device"
    }

    /// The engine's own exact-profile gate: `true` only on a supported
    /// machine/build with an arm64e.x1 RemoteCall offset table.
    var canApply: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return FluidityIsSupportedDevice()
        #endif
    }

    func prepareAccess(progress: @escaping (String) -> Void) async -> AccessState {
        #if targetEnvironment(simulator)
        return .unsupported("The Simulator has no SpringBoard to drive.")
        #else
        guard isTerminusEra else {
            return .unsupported("\(machine)/\(build) is outside the iOS 27 Terminus range.")
        }
        guard FluidityIsSupportedDevice() else {
            return .unsupported("\(machine)/\(build) has no verified RemoteCall profile.")
        }
        progress("Supported target \(machine)/\(build).")
        progress("Apply runs KASLR, the kernel exploit, then RemoteCall.")
        return .ready
        #endif
    }

    func apply(_ settings: AnimSettings, progress: @escaping (String) -> Void) async throws {
        #if targetEnvironment(simulator)
        throw AnimBackendError.unsupported("Device apply isn't available in the Simulator.")
        #else
        guard FluidityIsSupportedDevice() else {
            throw AnimBackendError.unsupported("\(machine)/\(build) has no verified RemoteCall profile.")
        }
        let s = settings.resolved
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            var finished = false
            FluidityApplyAnimationSpeed(s.isEnabled, s.openSpeed, s.closeSpeed, s.syncHomeAndWallpaper) { phase in
                if finished { return }
                switch phase.rawValue {
                case 1: progress("Resolving KASLR slide…")
                case 2: progress("Kernel read/write up.")
                case 3: progress("Locating SpringBoard…")
                case 4: progress("Applying settings… (1/3)")
                case 7: progress("Applying settings… (2/3)")
                case 8: progress("Applying settings… (3/3)")
                case 5:
                    finished = true
                    continuation.resume()
                case 6:
                    finished = true
                    continuation.resume(throwing: AnimBackendError.applyFailed(
                        "The live apply failed. If it keeps failing, reboot before trying again. Details are in Documents/Fluidity.log."))
                default:
                    break
                }
            }
        }
        #endif
    }
}
