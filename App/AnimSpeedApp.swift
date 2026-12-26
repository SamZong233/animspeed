import SwiftUI

@main
struct AnimSpeedApp: App {
    @StateObject private var state = AnimState(backend: DeviceGate.makeBackend())

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
        }
    }
}
