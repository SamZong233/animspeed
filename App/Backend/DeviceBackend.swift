import Foundation

/// Device backend. The scope is the iOS 27 range Terminus covers; the earlier
/// iOS 26 / DarkSword wave is out of scope and fails closed. The live-apply
/// path drives the RemoteCall engine (`demo/app/remotecall.m` in the Terminus
/// tree), which is NOT linked into this standalone build — so `canApply` is
/// `false` and `apply` throws until the engine is wired and verified on
/// hardware. See `docs/DEVICE.md` for the exact call sequence.
final class DeviceBackend: AnimBackend {
    let machine: String
    let build: String
    let isTerminusEra: Bool
    let isProfiledTarget: Bool

    private(set) var hasAppliedThisBoot = false

    /// iOS 27 carries build major 24 (26.x is 23). Below that is the DarkSword
    /// wave and out of scope.
    private static let terminusBuildMajor = 24

    /// Builds the RemoteCall engine is profiled against for live apply. The
    /// apply path admits only these once the engine is linked and verified.
    private static let profiledTargets: [(machine: String, build: String)] = [
        ("iPhone19,2", "24A446"),
        ("iPhone19,4", "24A94425"),
    ]

    init(machine: String, build: String) {
        self.machine = machine
        self.build = build
        self.isTerminusEra = (DeviceBackend.buildMajor(build) ?? 0) >= DeviceBackend.terminusBuildMajor
        self.isProfiledTarget = DeviceBackend.profiledTargets.contains {
            $0.machine == machine && $0.build == build
        }
    }

    private static func buildMajor(_ build: String) -> Int? {
        Int(build.prefix { $0.isNumber })
    }

    var name: String {
        isProfiledTarget ? "Terminus · \(machine)" : "Device"
    }

    // Live apply is gated until the RemoteCall engine is linked and verified on
    // hardware; see docs/DEVICE.md. Never flip this on without an on-device run.
    let canApply = false

    func prepareAccess(progress: @escaping (String) -> Void) async -> AccessState {
        guard isTerminusEra else {
            return .unsupported("\(machine)/\(build) is outside the iOS 27 Terminus range.")
        }
        guard isProfiledTarget else {
            return .unsupported("\(machine)/\(build) has no verified apply profile.")
        }
        progress("Matched profiled Terminus target \(machine)/\(build).")
        progress("RemoteCall engine not linked in this build; live apply gated.")
        return .ready
    }

    func apply(_ settings: AnimSettings) throws {
        // DEVICE TODO: drive the RemoteCall engine. Sequence in docs/DEVICE.md:
        //   1. rc_run: KASLR -> KRW -> take over a SpringBoard thread (once/boot).
        //   2. Convert each speed multiplier to the target's coefficient and
        //      cross it as an atof'd ASCII string (floats don't pass as ints).
        //   3. rc_msg/rc_session_call the chosen knob (UIKit drag coefficient or
        //      the window/transition layer speed), committed in a CA transaction.
        //   4. If syncHomeAndWallpaper, scale the Home/wallpaper layer too.
        // Gated until linked and verified on hardware, so canApply stays false.
        // Do NOT invent or call any kernel/RemoteCall API here.
        throw AnimBackendError.unsupported(
            "Live apply isn't wired in this build. See docs/DEVICE.md."
        )
    }
}
