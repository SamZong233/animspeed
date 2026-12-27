# Vendored engine (`Engine/`)

AnimSpeed's device apply is powered by a vendored copy of the **Fluidity /
Terminus** iOS 27 kernel read/write + RemoteCall engine. AnimSpeed's own code —
the SwiftUI UI, the `AnimBackend` architecture, and `DeviceBackend`'s bridge —
is original. The exploit engine is not, and is not rewritten here; no one
reimplements a kernel exploit from scratch.

## Sources

- **Terminus** — ANE kernel read/write primitive for iOS 27.0–27.2.1, by
  0xjohnny and contributors. GPL-3.0 with exceptions. Vendored under
  `sources/krw`, `sources/kaslr`, and the `resources/*.hwx` ANE carriers.
- **Fluidity** — RomashkaTea's SpringBoard animation-speed RemoteCall app built
  on Terminus (GPL-3.0). Vendored under `remotecall/` and `FluidityRun.m`.
  Upstream: <https://github.com/RomashkaTea/Fluidity>
- **libgrabkernel2** (Alfie CG, MIT) and **partial** (Dhinak G, MIT) under
  `third_party/`.

## Entry point

`DeviceBackend.swift` calls `FluidityApplyAnimationSpeed(...)` in
`FluidityRun.m`. It runs KASLR → the kernel exploit → RemoteCall, and divides
SpringBoard's live `SBFluidSwitcherAnimationSettings` response values by the
chosen speed. It can be reapplied without a reboot; reboot only after a failed
apply. Supported, verified targets gate through `FluidityIsSupportedDevice()`
(exact machine/build with an arm64e.x1 RemoteCall offset table), which includes
`iPhone19,2 / 24A446`.

## Local changes

- `FluidityRun.m`: `#import "bridging_header.h"` → `#import "FluidityRun.h"`.
  The upstream `bridging_header.h`, which declares the public surface
  (`FluidityPhase`, `FluidityIsSupportedDevice`, `FluidityApplyAnimationSpeed`),
  is vendored verbatim as `FluidityRun.h`.

Nothing else in the engine sources is modified. Upstream license texts are kept
in `LICENSE.txt`. AnimSpeed is GPL-3.0; Terminus (GPL-3.0 with exceptions) and
Fluidity (GPL-3.0) combine under GPLv3.
