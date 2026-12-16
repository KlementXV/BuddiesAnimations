import XCTest
@testable import BuddiesAnimations

final class BotBodyMotionTests: XCTestCase {
    func testJumpAnticipatesLiftsAndSettlesInPlace() {
        let crouch = BotBodyMotion.pose(for: .jump, elapsed: 0.064)
        let airborne = BotBodyMotion.pose(for: .jump, elapsed: 0.325)
        let landing = BotBodyMotion.pose(for: .jump, elapsed: 0.59)

        XCTAssertEqual(BotBodyMotion.pose(for: .jump, elapsed: 0), BotBodyPose())
        XCTAssertGreaterThan(crouch.offsetY, 0)
        XCTAssertGreaterThan(crouch.squash, 0)
        XCTAssertTrue((-0.22 ... -0.18).contains(airborne.offsetY))
        XCTAssertGreaterThan(landing.squash, crouch.squash)
        XCTAssertEqual([crouch.yaw, airborne.yaw, landing.yaw], [0, 0, 0])
        XCTAssertEqual(BotBodyMotion.pose(for: .jump, elapsed: BotBodyMotion.duration), BotBodyPose())
    }

    func testSpinningJumpSharesTheJumpAndCompletesItsTurnBeforeTouchdown() {
        let times = [0.105, 0.22, 0.325, 0.43, 0.535]
        let spinning = times.map { BotBodyMotion.pose(for: .spinningJump, elapsed: $0) }
        let straight = times.map { BotBodyMotion.pose(for: .jump, elapsed: $0) }

        XCTAssertEqual(spinning.map(\.offsetY), straight.map(\.offsetY))
        XCTAssertEqual(spinning.map(\.squash), straight.map(\.squash))
        XCTAssertEqual(spinning.first?.yaw, 0)
        XCTAssertTrue(zip(spinning, spinning.dropFirst()).allSatisfy { $0.0.yaw < $0.1.yaw })
        XCTAssertEqual(spinning.last?.yaw, 360)
        XCTAssertEqual(BotBodyMotion.pose(for: .spinningJump, elapsed: BotBodyMotion.duration), BotBodyPose())
    }

    func testSaltoFlipsForwardOnceInTheAir() {
        let jump = BotBodyMotion.salto
        let crouch = BotBodyMotion.pose(for: .salto, elapsed: jump.takeoff * 0.62)
        let midair = BotBodyMotion.pose(for: .salto, elapsed: (jump.takeoff + jump.touchdown) / 2)
        let landed = BotBodyMotion.pose(for: .salto, elapsed: jump.touchdown)

        XCTAssertGreaterThan(crouch.offsetY, 0)
        XCTAssertLessThan(midair.offsetY, -0.28)
        XCTAssertEqual(midair.pitch, 180, accuracy: 10)
        XCTAssertEqual(midair.rotation, 0)
        XCTAssertGreaterThan(midair.squash, 0, "The body tucks while flipping")
        XCTAssertEqual(landed.pitch, 360, accuracy: 0.001)
        XCTAssertEqual(landed.yaw, 0)
    }

    func testDoubleSpinTurnsTwiceBeforeTouchdown() {
        let jump = BotBodyMotion.doubleSpin
        let times = stride(from: jump.takeoff, through: jump.touchdown, by: 0.05).map { $0 }
        let spins = times.map { BotBodyMotion.pose(for: .doubleSpin, elapsed: $0).yaw }

        XCTAssertTrue(zip(spins, spins.dropFirst()).allSatisfy { $0.0 <= $0.1 })
        XCTAssertEqual(BotBodyMotion.pose(for: .doubleSpin, elapsed: jump.touchdown).yaw, 720, accuracy: 0.001)
        XCTAssertLessThan(BotBodyMotion.pose(for: .doubleSpin, elapsed: (jump.takeoff + jump.touchdown) / 2).offsetY, -0.25)
        XCTAssertEqual(BotBodyMotion.pose(for: .doubleSpin, elapsed: jump.touchdown).rotation, 0)
    }

    func testRetriggerStartsAtTheDisplayedPoseAndBlendsIntoTheNextGesture() {
        let source = BotBodyPose(offsetY: -0.17, squash: 0.04, yaw: 80)
        let retargeted = BotBodyMotion.pose(for: .jump, elapsed: 0.075, from: source)

        XCTAssertEqual(BotBodyMotion.pose(for: .jump, elapsed: 0, from: source), source)
        XCTAssertGreaterThan(retargeted.offsetY, source.offsetY)
        XCTAssertGreaterThan(retargeted.yaw, 0)
        XCTAssertLessThan(retargeted.yaw, source.yaw)
        XCTAssertEqual(
            BotBodyMotion.pose(for: .jump, elapsed: 0.16, from: source),
            BotBodyMotion.pose(for: .jump, elapsed: 0.16)
        )
    }

    func testCancellationReleasesTheSampledGestureWithoutPlayingANewOne() {
        let source = BotBodyPose(offsetY: -0.17, squash: 0.08, yaw: -65)
        let settling = BotBodyMotion.pose(for: nil, elapsed: 0.075, from: source)

        XCTAssertEqual(BotBodyMotion.pose(for: nil, elapsed: 0, from: source), source)
        XCTAssertGreaterThan(settling.offsetY, source.offsetY)
        XCTAssertLessThan(settling.offsetY, 0)
        XCTAssertGreaterThan(settling.yaw, source.yaw)
        XCTAssertLessThan(settling.yaw, 0)
        XCTAssertEqual(BotBodyMotion.pose(for: nil, elapsed: 0.15, from: source), BotBodyPose())
        XCTAssertEqual(BotBodyMotion.pose(for: .spinningJump, elapsed: .nan, from: source), source)
    }

    func testNewGesturesAreDistinctAndSettleAtTheirPreviewDuration() {
        let nod = BotBodyMotion.pose(for: .nod, elapsed: 0.15)
        let shake = BotBodyMotion.pose(for: .shakeHead, elapsed: 0.22)
        let greeting = BotBodyMotion.pose(for: .greet, elapsed: 0.32)
        let celebration = BotBodyMotion.pose(for: .celebrate, elapsed: 0.25)

        XCTAssertGreaterThan(nod.offsetY, 0)
        XCTAssertLessThan(shake.yaw, 0)
        XCTAssertGreaterThan(greeting.rotation, 0)
        XCTAssertNotEqual(greeting.accessoryRotation, 0)
        XCTAssertLessThan(celebration.offsetY, 0)
        XCTAssertGreaterThan(celebration.applying(to: .init()).eyeArch, 0.8)
        for animation in BotBodyAnimation.allCases {
            XCTAssertEqual(BotBodyMotion.pose(for: animation, elapsed: animation.duration), BotBodyPose())
        }
    }
}

final class BotTurnPitchTests: XCTestCase {
    func testForwardFlipCarriesTheFaceDownAndHidesItHalfway() {
        let front = BotTurn.front.eye(at: -0.05)
        let tipping = BotTurn(degrees: 40).eye(at: -0.05)
        let upsideDown = BotTurn(degrees: 180).eye(at: -0.05)

        XCTAssertEqual(front.offsetX, -0.05, accuracy: 1e-9)
        XCTAssertEqual(front.opacity, 1)
        XCTAssertGreaterThan(tipping.offsetX, front.offsetX, "The face moves down as the top tips forward")
        XCTAssertLessThan(tipping.widthScale, 1)
        XCTAssertEqual(upsideDown.opacity, 0)
    }
}
