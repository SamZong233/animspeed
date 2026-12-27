import SwiftUI

/// The single screen: an access/status banner, the speed controls, and the
/// live-apply action. Every control binds through `AnimState`.
struct RootView: View {
    @EnvironmentObject private var state: AnimState

    var body: some View {
        NavigationStack {
            List {
                Section {
                    accessBanner
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                animationSection
                applySection
            }
            .listStyle(.insetGrouped)
            .navigationTitle("AnimSpeed")
            .alert("Something went wrong", isPresented: errorAlertBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(state.errorMessage ?? "")
            }
        }
    }

    // MARK: - Animation controls

    @ViewBuilder
    private var animationSection: some View {
        Section {
            Toggle("Enable", isOn: $state.settings.isEnabled)
        } footer: {
            if !state.settings.isEnabled {
                Text("Stock speed is applied while this is off. Turning it off doesn't undo an applied speed — reboot to return to stock.")
            }
        }

        Section("Animation") {
            speedRow("Open speed", value: $state.settings.openSpeed)
            speedRow("Close speed", value: $state.settings.closeSpeed)
        }

        Section {
            Toggle("Sync Home Screen & Wallpaper", isOn: $state.settings.syncHomeAndWallpaper)
                .disabled(!state.settings.isEnabled)
        } footer: {
            Text("Scale the Home Screen and wallpaper transition with the same speed.")
        }
    }

    @ViewBuilder
    private func speedRow(_ title: String, value: Binding<Double>) -> some View {
        VStack(spacing: 8) {
            LabeledContent(title) {
                Text(multiplier(value.wrappedValue))
                    .monospacedDigit()
            }
            Slider(value: value, in: AnimSettings.speedRange, step: 0.05)
                .accessibilityValue(multiplier(value.wrappedValue))
        }
        .disabled(!state.settings.isEnabled)
    }

    // MARK: - Apply

    @ViewBuilder
    private var applySection: some View {
        Section {
            if state.isApplying {
                HStack(spacing: 12) {
                    ProgressView().controlSize(.small)
                    Text(state.applyProgress ?? "Applying…")
                        .foregroundStyle(.secondary)
                }
            } else {
                Button("Apply") { Task { await state.apply() } }
                    .buttonStyle(.borderedProminent)
                    .disabled(!state.canApplyNow)
            }
        } footer: {
            if state.canApply {
                if state.lastApplyOK {
                    Text("Applied live to SpringBoard. Adjust and apply again anytime; reboot only if an apply fails.")
                } else {
                    Text("Applies live to SpringBoard through RemoteCall. You can apply again after changing values.")
                }
            }
        }
    }

    // MARK: - Access banner

    @ViewBuilder
    private var accessBanner: some View {
        GlassEffectContainer {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: bannerSymbol)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.backendName)
                            .font(.headline)
                        Text(accessDescription)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }

                if !state.canApply {
                    Text("This device has no verified RemoteCall profile, so live apply is unavailable.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                switch state.access {
                case .idle, .failed:
                    if state.canApply {
                        Button("Prepare Access") {
                            Task { await state.prepareAccess() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                case .preparing:
                    ProgressView()
                        .controlSize(.small)
                case .ready, .unsupported:
                    EmptyView()
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 18))
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }

    private var bannerSymbol: String {
        switch state.access {
        case .idle: return "lock"
        case .preparing: return "hourglass"
        case .ready: return "checkmark.seal"
        case .unsupported: return "exclamationmark.triangle"
        case .failed: return "xmark.octagon"
        }
    }

    private var accessDescription: String {
        switch state.access {
        case .idle: return state.canApply ? "Access not prepared." : "Live apply unavailable."
        case .preparing(let line): return line
        case .ready: return state.canApply ? "Ready to apply." : "Live apply unavailable."
        case .unsupported(let reason): return reason
        case .failed(let reason): return reason
        }
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { state.errorMessage != nil },
            set: { presented in if !presented { state.errorMessage = nil } }
        )
    }

    private func multiplier(_ value: Double) -> String {
        String(format: "%.2f×", value)
    }
}
