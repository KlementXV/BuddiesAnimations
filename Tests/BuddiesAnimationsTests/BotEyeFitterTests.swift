import SwiftUI
import XCTest
@testable import BuddiesAnimations

final class BotEyeFitterTests: XCTestCase {
    func testNeutralGazeMatchesMurmurFaceGeometry() {
        for style in BotStyle.presets {
            let traits = style.traits
            let face = BuddyFace(traits: traits, size: 100)
            XCTAssertEqual(face.width, traits.w * 0.102 * traits.eyeScale)
            XCTAssertEqual(face.height, face.width * 1.85)
            XCTAssertEqual(face.gap, traits.w * traits.eyeGap)
            let center = face.center(for: .center, pose: BotPose(), in: traits.body(tiny: false))
            XCTAssertEqual(center, CGPoint(x: 50, y: traits.top + traits.h * traits.eyeY))
        }
    }

    func testSmallAvatarsRetainLegiblePills() {
        for style in BotStyle.presets {
            for size in [16.0, 20, 23, 24] {
                let face = BuddyFace(traits: style.traits, size: size)
                XCTAssertGreaterThanOrEqual(face.width * size / 100, (size < 24 ? 2.2 : 1.6) - 0.001)
                XCTAssertGreaterThanOrEqual(face.height * size / 100, (size < 24 ? 4.2 : 3.0) - 0.001)
                XCTAssertLessThan(face.width, face.gap)
            }
        }
    }

    func testLookingAtACornerKeepsBothEyesInsideTheArch() {
        for style in BotStyle.presets {
            for size in [20.0, 44, 160] {
                let face = BuddyFace(traits: style.traits, size: size)
                let outline = style.traits.body(tiny: size < 24)
                for x in [-1.0, 1.0] {
                    let gaze = BotGaze(x: x, y: -1)
                    let center = face.center(for: gaze, pose: BotPose(), in: outline)
                    XCTAssertGreaterThan((center.x - 50) * x, 0)
                    XCTAssertLessThan(center.y, face.centerY)
                    for side in [-1.0, 1.0] {
                        let corner = CGPoint(x: center.x + side * (face.gap + face.width) / 2,
                                             y: center.y - face.height / 2)
                        XCTAssertTrue(outline.contains(corner), "\(style.seed) at \(size) pt")
                    }
                    let closed = face.center(for: gaze, pose: BotPose(eyeOpen: 0.1), in: outline)
                    XCTAssertEqual(center, closed)
                }
            }
        }
    }
}
