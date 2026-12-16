# BuddiesAnimations

[![CI](https://github.com/KlementXV/BuddiesAnimations/actions/workflows/ci.yml/badge.svg)](https://github.com/KlementXV/BuddiesAnimations/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
![Swift 6](https://img.shields.io/badge/Swift-6-orange.svg)
![iOS 17+ | macOS 14+](https://img.shields.io/badge/platforms-iOS%2017%2B%20%7C%20macOS%2014%2B-lightgrey.svg)

Animated [Murmur](https://github.com/getumbrel/murmur) Buddies for SwiftUI. Each one is drawn at runtime, with no image assets or dependencies, and shows what your assistant is doing: listening, thinking, speaking, waiting and more.

![Four Buddies greeting, flipping, spinning and celebrating](docs/images/gestures.gif)

## Install

Requires iOS 17 or macOS 14, and a Swift 6 toolchain.

In Xcode, choose **File → Add Package Dependencies…**, paste `https://github.com/KlementXV/BuddiesAnimations`, select the `main` branch and add the `BuddiesAnimations` product to your target.

In a `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/KlementXV/BuddiesAnimations", branch: "main")
],
targets: [
    .target(name: "MyApp", dependencies: ["BuddiesAnimations"])
]
```

You can also [build a static XCFramework](#static-xcframework).

## Quick start

```swift
import BuddiesAnimations
import SwiftUI

struct Assistant: View {
    let state: BotState
    @State private var gesture: BotBodyAction?

    var body: some View {
        BotView(style: .atlas, state: state, bodyAction: gesture)
            .frame(width: 120, height: 120)
            .onTapGesture { gesture = BotBodyAction(.greet) }
    }
}
```

Change `state` and the Buddy moves smoothly to its new pose.

## Choose a Buddy

![The eight preset Buddies](docs/images/presets.png)

Use one of the eight presets, also listed in `BotStyle.presets`, or generate your own:

```swift
BotStyle(seed: "basil", hue: 160)                      // accessory chosen by the seed
BotStyle(seed: "basil", hue: 160, accessory: .sprout)  // accessory chosen by you
```

- **`seed`** sets the proportions, face and rhythm. The same seed gives the same Buddy on every device, so an agent's identifier works well.
- **`hue`** is an OKLCH angle in degrees. `BotStyle.hues` lists the twelve hues of Murmur's palette.
- **`accessory`** is `.none`, `.sprout`, `.tuft` or `.antenna`.

## States

![The fifteen states](docs/images/states.png)

| State | What the Buddy does |
| --- | --- |
| `.idle` | Breathes, blinks and glances around |
| `.listening` | Nods along with open eyes |
| `.thinking` | Looks up and to the side |
| `.working` | Makes quick double hops while scanning from side to side |
| `.waiting` | Glows and bounces to ask for attention |
| `.speaking` | Pulses with the strength set by `intensity` |
| `.done` | Leaps once, then smiles and sways |
| `.error` | Shivers, then slumps |
| `.offline` | Turns grey and sleeps |
| `.reading` | Sweeps its eyes along lines of text |
| `.happy` | Bounces and sways with smiling eyes |
| `.sad` | Droops and sighs |
| `.surprised` | Startles, then stays stretched with wide eyes |
| `.resting` | Rests with closed eyes |
| `.loading` | Collapses into a three-dot activity indicator |

## Gestures and expressions

Gestures play once over the current state. Each action has its own identity, so create a new one to replay a gesture:

```swift
bodyAction = BotBodyAction(.salto)
eyeAction = BotEyeAction(.winkLeft)
```

- **Body** (`bodyAction`): `.jump`, `.spinningJump`, `.salto`, `.doubleSpin`, `.nod`, `.shakeHead`, `.greet`, `.celebrate`
- **Eyes** (`eyeAction`): `.blink`, `.doubleBlink`, `.winkLeft`, `.winkRight`, `.lookAround`, `.eyeRoll`

Gestures do not play during `.loading`.

Set `expression` to override the eyes of the current state: `.neutral`, `.joyful`, `.surprised`, `.skeptical`, `.focused`, `.sleepy` or `.sad`. The default, `.automatic`, follows the state.

## `BotView` options

| Parameter | Default | Description |
| --- | --- | --- |
| `style` | `.atlas` | Seed, hue and accessory |
| `state` | `.idle` | Current activity |
| `gaze` | `nil` | Where to look: `BotGaze(x:y:)`, from −1 (left, up) to 1 (right, down). `nil` lets the state decide |
| `intensity` | `0.65` | Speech movement, from 0 to 1 |
| `isAnimated` | `true` | Set to `false` for still poses, such as in a picker |
| `expression` | `.automatic` | Eye expression |
| `eyeAction` | `nil` | One-shot eye animation |
| `bodyAction` | `nil` | One-shot body gesture |
| `idleMotion` | `0.5` | Movement in `.idle` and `.resting`, from 0 to 1 |
| `blinkSpeed` | `1` | Automatic blinking, from 0 (off) to 2 (twice as fast) |
| `isFrozen` | `false` | Pauses on the current pose |
| `animationPreview` | `nil` | Shows the gestures at a fixed time: `BotAnimationPreview(elapsed:)`, in seconds |

## Accessibility

When the system's Reduce Motion setting is on, Buddies show still poses. VoiceOver reads the label "Buddy" with the current state and expression as its value, in English. Add your own `.accessibilityLabel` and `.accessibilityValue` to change or localize them.

## Migrate from BotAnimations

This package replaces [BotAnimations](https://github.com/KlementXV/BotAnimations). Link the `BuddiesAnimations` product and change the import. Type names such as `BotView` and `BotState` are unchanged, but the mascots are new: replace earlier styles such as `.orbit` with a preset or a seed. Custom silhouettes, wings, companions and the Bot Studio demo app are not included.

## Development

```bash
swift test
```

### Static XCFramework

With Xcode installed, run:

```bash
bash Scripts/xcframework.sh
```

This creates `.build/BuddiesAnimations.xcframework.zip` for iOS devices, the iOS Simulator and macOS. Unzip it, add `BuddiesAnimations.xcframework` to your app target and select **Do Not Embed**. Use either the XCFramework or the Swift package, not both, and keep the included MIT notice.

## Credits and license

The Buddies come from [Murmur](https://github.com/getumbrel/murmur) by Umbrel, Inc. The geometry, color conversion and motion curves are adapted from its [`buddy.tsx`](https://github.com/getumbrel/murmur/blob/master/src/ui/buddy.tsx) and [`buddy.css`](https://github.com/getumbrel/murmur/blob/master/src/ui/buddy.css). This is an independent port, not an Umbrel project.

Released under the [MIT license](LICENSE).
