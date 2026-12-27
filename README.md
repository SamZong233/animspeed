# AnimSpeed

Scale SpringBoard's app open/close animation speed and apply it live, on one
owner-operated research device. Separate open and close speed, an Enable switch,
and an option to scale the Home Screen and wallpaper transition with it.

AnimSpeed applies through the [Terminus](https://github.com/) RemoteCall engine,
which takes over a SpringBoard thread once per boot — so it applies **once per
boot; reboot before applying again**. This is personal, on-device research on
hardware the owner controls and signs for themselves. It is not for other
people's devices and not for distribution.

## Scope

Targets the iOS 27 range Terminus covers (`iPhone19,2` / iOS 27.0.1 `24A446`,
and `iPhone19,4`). The earlier iOS 26 / DarkSword wave is out of scope.

## Status

- **Simulator:** the full UI runs on `PreviewBackend` — build, run, and iterate
  with no exploit.
- **Device:** the live-apply path drives the RemoteCall engine, which is not
  vendored here; `canApply` is `false` and apply is gated until the engine is
  linked and the sequence is verified on hardware. See
  [`docs/DEVICE.md`](docs/DEVICE.md).

## Screenshots

Running in the iOS 27.0 Simulator (iPhone 18 Pro) on `PreviewBackend`:

![AnimSpeed](docs/screenshots/animspeed.png)

## Build

```sh
xcodegen generate
xcodebuild -scheme AnimSpeed -destination 'generic/platform=iOS Simulator' build
```

The owner signs and installs the device build themselves. Nothing here
auto-installs, and nothing is reported "applied" until confirmed on the device.

## Layout

See [`docs/SPEC.md`](docs/SPEC.md) for the module manifest and the view contract.

## Licence

GPL-3.0, matching the Terminus KRW backend it builds on. The flag/tweak design
is informed by community work (e.g. `RomashkaTea/ios-flagflipper`); behaviour
studied, source not copied — this code is original.
