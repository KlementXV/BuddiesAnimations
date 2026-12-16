import SwiftUI

/// The four head variants of a Murmur Buddy.
public enum BotAccessory: String, CaseIterable, Sendable {
    case none, sprout, tuft, antenna
}

/// A Murmur Buddy. A stable seed gives the same proportions, face and rhythm on every device.
public struct BotStyle: Equatable, Sendable {
    public let seed: String
    public let hue: Double
    let traits: BuddyTraits

    /// The accessory actually worn, including the one chosen by the seed.
    public var accessory: BotAccessory { traits.acc }

    /// The midtone of the body's radial gradient at rest.
    public var bodyColor: Color { Oklch(0.66, 0.19, hue).color }

    /// Generates all traits, including the accessory, from the agent's identifier.
    /// An empty identifier uses Murmur's "buddy" seed. The OKLCH hue is in degrees.
    public init(seed: String, hue: Double = 278) {
        self.init(seed: seed, hue: hue, traits: BuddyTraits(seed: seed))
    }

    /// Overrides the generated accessory. Use `.none` for a bare head.
    public init(seed: String, hue: Double = 278, accessory: BotAccessory) {
        self.init(seed: seed, hue: hue, traits: BuddyTraits(seed: seed, accessory: accessory))
    }

    private init(seed: String, hue: Double, traits: BuddyTraits) {
        self.seed = seed
        let angle = hue.isFinite ? hue.truncatingRemainder(dividingBy: 360) : 278
        self.hue = angle < 0 ? angle + 360 : angle
        self.traits = traits
    }

    /// The picker palette from Murmur's shared/hues.ts.
    public static let hues: [Double] = [278, 250, 222, 192, 160, 128, 82, 52, 28, 4, 338, 308]

    /// Murmur's example agents, in gallery order (src/buddy-main.tsx).
    public static let presets: [Self] = [.atlas, .juniper, .wren, .nova, .pip, .sage, .milo, .iris]
    public static let atlas = Self(seed: "atlas", hue: 278)
    public static let juniper = Self(seed: "juniper", hue: 28)
    public static let wren = Self(seed: "wren", hue: 192)
    public static let nova = Self(seed: "nova", hue: 250)
    public static let pip = Self(seed: "pip", hue: 82)
    public static let sage = Self(seed: "sage", hue: 160)
    public static let milo = Self(seed: "milo", hue: 338)
    public static let iris = Self(seed: "iris", hue: 128)
}
