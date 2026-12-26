import Foundation

// Core, backend-agnostic model. No kernel, RemoteCall, or SwiftUI types here —
// this is the contract every AnimSpeed module shares.

/// SpringBoard app open/close animation speed, expressed in the user's terms:
/// a multiplier where `1.0` is stock, below `1.0` is slower, above is faster.
/// The backend converts a multiplier to whatever coefficient the live target
/// uses (UIKit's drag coefficient is the inverse, for example).
struct AnimSettings: Equatable {
    /// Whether the override is active. When off, the backend applies stock.
    var isEnabled: Bool
    /// App-open speed multiplier (`1.0` = stock).
    var openSpeed: Double
    /// App-close / dismiss speed multiplier (`1.0` = stock).
    var closeSpeed: Double
    /// Scale the Home Screen and wallpaper transition with the same speed, not
    /// just the app window.
    var syncHomeAndWallpaper: Bool

    static let stock = AnimSettings(
        isEnabled: false,
        openSpeed: 1,
        closeSpeed: 1,
        syncHomeAndWallpaper: false
    )

    /// Allowed multiplier range for the sliders. 0.25× (four times slower) to
    /// 3× (three times faster); 1× is stock.
    static let speedRange: ClosedRange<Double> = 0.25...3.0

    /// A multiplier snapped into range, so out-of-range values can never reach
    /// the apply path.
    static func clampSpeed(_ value: Double) -> Double {
        min(max(value, speedRange.lowerBound), speedRange.upperBound)
    }

    /// The effective settings to apply: stock when disabled, otherwise the
    /// clamped values. Keeps the "Enable" switch honest end to end.
    var resolved: AnimSettings {
        guard isEnabled else { return .stock }
        return AnimSettings(
            isEnabled: true,
            openSpeed: AnimSettings.clampSpeed(openSpeed),
            closeSpeed: AnimSettings.clampSpeed(closeSpeed),
            syncHomeAndWallpaper: syncHomeAndWallpaper
        )
    }
}
