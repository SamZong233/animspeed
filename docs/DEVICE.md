# Live apply path (SpringBoard animation speed)

This is why `DeviceBackend.canApply` is `false` until the owner wires the
RemoteCall engine and verifies on hardware, and the exact sequence the apply
path runs once it is wired. **No kernel offset or SpringBoard symbol here is
guessed and tried blind on a live device — each is confirmed against the exact
24A446 build first.**

## Scope

Targets the iOS 27 range Terminus covers (build major 24). The iOS 26 /
DarkSword wave is out of scope and fails closed in `prepareAccess`. Live apply
admits only verified build profiles (`iPhone19,2/24A446`, `iPhone19,4/24A94425`).

## The engine this reuses

`demo/app/remotecall.m` (in the Terminus tree) is the live-apply engine. After
KASLR + KRW it takes over a thread in **SpringBoard** and runs code there:

- `rc_session_call(s, fn, args, argc, timeout)` — call a C function in SpringBoard.
- `rc_msg(s, recv, "sel", nargs, …)` — send an ObjC message in SpringBoard.

Addresses resolve locally via `dlsym` and are valid in SpringBoard because it
shares the dyld cache at the same slide. **Floats don't pass cleanly as integer
args** — a decimal is planted as an ASCII string and parsed by `atof` *inside*
SpringBoard. Effects must land in a CoreAnimation transaction / the right
run-loop turn, and the takeover is **one clean apply per boot** (reboot to
retry). This standalone repo does not vendor the engine; it is linked in the
Terminus tree.

## Speed → coefficient

The UI speaks in a multiplier where `1.0` is stock, `<1` slower, `>1` faster.
UIKit's drag coefficient is the **inverse** (a coefficient of `2.0` runs
animations at half speed). The bridge converts `coefficient = 1.0 / multiplier`,
clamps it, and crosses it as an `atof`'d ASCII string. Open and close carry
separate multipliers, so each maps to its own coefficient.

## Candidate knobs (one is chosen and verified on device)

1. **UIKit drag coefficient** — `UIAnimationDragCoefficient()` scales every UIKit
   animation SpringBoard runs. The cleanest global speed *if* its backing global
   is writable via KRW or a setter. Separate open/close is approximated by
   applying around each transition. **Preferred — most version-stable.**
2. **Layer speed on the transition/window layers** —
   `rc_msg(layer, "setSpeed:", coeff)` on the app open/close transition layers.
   Direct and per-transition, but the exact layer is version-specific.
3. **Per-transition animator params** — `SBFluidSwitcherAnimationFactory` /
   the app-open animator spring parameters. Most faithful, most fragile across
   builds.

`syncHomeAndWallpaper` extends the scaling to the Home Screen / wallpaper
transition layer in addition to the app window.

## Apply sequence (once the engine is linked)

```
1. rc_run()                         // KASLR -> KRW -> own a SpringBoard thread
2. for each of open, close:
     coeff = clamp(1.0 / multiplier)
     plant "<coeff>" as ASCII in a SpringBoard scratch buffer
     rc_session_call(atof, {bufPtr})         // float parsed in SpringBoard
     apply the chosen knob with that value, inside a CA transaction
3. if syncHomeAndWallpaper: scale the Home/wallpaper transition layer too
4. commit; report applied. Refuse further applies until reboot.
```

## Decision

`DeviceBackend.apply` is a gated stub that throws until the engine is linked and
the sequence is verified on `iPhone19,2/24A446`. `canApply` stays `false`;
`PreviewBackend` exercises the whole UI in the Simulator. Pursue knob 1 first,
fall back to 2. Never report "applied" until the owner confirms it on the device.
