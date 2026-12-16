import SwiftUI
import XCTest
@testable import BuddiesAnimations

final class BotStyleTests: XCTestCase {
    func testGalleryMatchesMurmurAgentsAndPalette() {
        let agents: [(BotStyle, String, Double)] = [
            (.atlas, "atlas", 278), (.juniper, "juniper", 28),
            (.wren, "wren", 192), (.nova, "nova", 250),
            (.pip, "pip", 82), (.sage, "sage", 160),
            (.milo, "milo", 338), (.iris, "iris", 128)
        ]
        XCTAssertEqual(BotStyle.presets, agents.map { $0.0 })
        for (style, seed, hue) in agents {
            XCTAssertEqual(style, BotStyle(seed: seed, hue: hue))
        }
        XCTAssertEqual(BotStyle.hues, [278, 250, 222, 192, 160, 128, 82, 52, 28, 4, 338, 308])
    }

    func testAtlasMatchesMurmurGeometryAndRhythm() {
        // Reference values from traitsFor("atlas") in Murmur's src/ui/buddy.tsx.
        let traits = BotStyle.atlas.traits
        XCTAssertEqual(traits.w, 62.06396233337, accuracy: 1e-10)
        XCTAssertEqual(traits.h, 79.90633122157305, accuracy: 1e-10)
        XCTAssertEqual(traits.tilt, -1.6120791159570218, accuracy: 1e-10)
        XCTAssertEqual(traits.eyeGap, 0.2662558552226983, accuracy: 1e-10)
        XCTAssertEqual(traits.eyeY, 0.3070694561698474, accuracy: 1e-10)
        XCTAssertEqual(traits.breath, 5.556007463252172, accuracy: 1e-10)
        XCTAssertEqual(traits.blink, 6.476695581991225, accuracy: 1e-10)
        XCTAssertTrue(traits.doubleBlink)
        XCTAssertEqual(traits.phase, 0.5583820194005966, accuracy: 1e-10)
    }

    func testSeedsFollowJavaScriptUTF16AndEmptyFallback() {
        // The last character contributes two UTF-16 code units to the hash.
        let traits = BotStyle(seed: "étoile🌱").traits
        XCTAssertEqual(traits.w, 66.90802526241168, accuracy: 1e-10)
        XCTAssertEqual(traits.phase, 0.45058035221882164, accuracy: 1e-10)
        XCTAssertEqual(BotStyle(seed: "").traits, BotStyle(seed: "buddy").traits)
    }

    func testHueWrapsAndDoesNotChangeTheSeededTraits() {
        let atlas = BotStyle.atlas
        for hue in [-82.0, 638, .nan, .infinity, -.infinity] {
            XCTAssertEqual(BotStyle(seed: "atlas", hue: hue).hue, atlas.hue)
        }
        XCTAssertEqual(BotStyle(seed: "atlas", hue: 360).hue, 0)
        let recolored = BotStyle(seed: "atlas", hue: 28)
        XCTAssertEqual(recolored.traits, atlas.traits)
        XCTAssertNotEqual(recolored.bodyColor, atlas.bodyColor)
    }

    func testAccessoriesAndCheeksComeFromTheSeed() {
        XCTAssertEqual(BotStyle.atlas.accessory, .none)
        XCTAssertEqual(BotStyle(seed: "basil").accessory, .sprout)
        XCTAssertEqual(BotStyle(seed: "koi").accessory, .tuft)
        XCTAssertEqual(BotStyle.sage.accessory, .antenna)
        XCTAssertTrue(BotStyle.sage.traits.rosy)
        XCTAssertFalse(BotStyle.wren.traits.rosy)
    }

    func testOverridingTheAccessoryPreservesTheOtherRandomChoices() {
        let atlas = BotStyle.atlas
        let decorated = BotStyle(seed: atlas.seed, accessory: .sprout)
        XCTAssertEqual(decorated.accessory, .sprout)
        XCTAssertEqual(decorated.traits.h, 79, "Leave headroom for the accessory")
        XCTAssertEqual(decorated.traits.w, atlas.traits.w)
        XCTAssertEqual(decorated.traits.eyeScale, atlas.traits.eyeScale)
        XCTAssertEqual(decorated.traits.phase, atlas.traits.phase)
        XCTAssertEqual(BotStyle(seed: "sage", accessory: .none).accessory, .none)
    }

    func testTinyBodyHasAShallowerGapBetweenTheFeet() {
        for style in [BotStyle.atlas, .sage] {
            let normal = style.traits.body(tiny: false)
            let tiny = style.traits.body(tiny: true)
            XCTAssertFalse(normal.contains(CGPoint(x: 50, y: 80)))
            XCTAssertTrue(tiny.contains(CGPoint(x: 50, y: 80)))
            for path in [normal, tiny] {
                XCTAssertEqual(path.boundingRect.maxY, 91, accuracy: 0.01)
                XCTAssertEqual(path.boundingRect.minY, style.traits.top, accuracy: 0.01)
                XCTAssertTrue(path.contains(CGPoint(x: 35, y: 89)))
                XCTAssertTrue(path.contains(CGPoint(x: 65, y: 89)))
                XCTAssertFalse(path.contains(CGPoint(x: 50, y: 89)))
            }
        }
    }
}
