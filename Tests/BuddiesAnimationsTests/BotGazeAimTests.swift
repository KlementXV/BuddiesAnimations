import XCTest
@testable import BuddiesAnimations

final class BotGazeAimTests: XCTestCase {
    func testExplicitGazeOverridesAmbientGazeIncludingCenter() {
        let pose = BotMotion.pose(for: .reading, elapsed: 0, phase: 0, intensity: 1, reduceMotion: false)
        let target = BotGaze(x: 0.5, y: -0.5)
        XCTAssertEqual(BotGazeAim(nil).direction(in: pose), BotGaze(x: pose.gazeX, y: pose.gazeY))
        XCTAssertEqual(BotGazeAim(.center).direction(in: pose), .center)
        XCTAssertEqual(BotGazeAim(target).direction(in: pose), target)
    }

    func testReleasingAnExplicitTargetBlendsIntoAmbientGaze() {
        let pose = BotPose(gazeX: 0.5, gazeY: -0.5)
        let target = BotGazeAim(BotGaze(x: 0.75, y: 0.75))
        let released = target.interpolated(to: BotGazeAim(nil), progress: 0.5)
        XCTAssertEqual(released.direction(in: pose), BotGaze(x: 0.625, y: 0.125))
    }

    func testEyeGestureStillOverridesAnExplicitTargetTemporarily() {
        let pose = BotPose(gazeX: 0.5, gazeY: -0.5)
        let aim = BotGazeAim(BotGaze(x: 0.75, y: 0.75))
        let lookingAround = BotMotion.apply(.lookAround, to: pose, elapsed: 0.3)
        XCTAssertEqual(lookingAround.eyeGazeWeight, 0, accuracy: 1e-8)
        XCTAssertEqual(aim.direction(in: lookingAround), BotGazeAim(nil).direction(in: lookingAround))
        XCTAssertEqual(aim.direction(in: BotMotion.apply(.lookAround, to: pose, elapsed: 2)), aim.direction(in: pose))
    }
}
