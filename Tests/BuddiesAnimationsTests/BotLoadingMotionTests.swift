import XCTest
@testable import BuddiesAnimations

final class BotLoadingMotionTests: XCTestCase {
    func testLoadingPoseIgnoresExpressionsAndInterpolatesInBothDirections() {
        let loading = BotMotion.pose(for: .loading, elapsed: 0, phase: 0, intensity: 0, reduceMotion: false)
        let stillLoading = BotMotion.pose(
            for: .loading, elapsed: 10, phase: 3, intensity: 1, reduceMotion: true, expression: .surprised
        )
        XCTAssertEqual(loading, BotPose(loadingProgress: 1))
        XCTAssertEqual(stillLoading, loading)

        let mascot = BotPose()
        let halfway = mascot.interpolated(to: loading, progress: 0.5)
        XCTAssertEqual(halfway.loadingProgress, 0.5)
        XCTAssertEqual(loading.interpolated(to: mascot, progress: 0.5), halfway)
        XCTAssertEqual(halfway.interpolated(to: mascot, progress: 0), halfway)
        XCTAssertEqual(halfway.interpolated(to: mascot, progress: 1), mascot)
    }

    func testCollapseFadesEyesAndRevealsSideDotsLast() {
        let mascot = BotLoadingMotion.frame(progress: 0, elapsed: 0, reduceMotion: false)
        let collapsing = BotLoadingMotion.frame(progress: 0.55, elapsed: 0, reduceMotion: false)
        let becomingDot = BotLoadingMotion.frame(progress: 0.80, elapsed: 0, reduceMotion: false)

        XCTAssertEqual(mascot.mascotScale, 1)
        XCTAssertEqual(mascot.mascotOpacity, 1)
        XCTAssertEqual(mascot.eyesOpacity, 1)
        XCTAssertEqual(mascot.dots.map(\.opacity), [0, 0, 0])
        XCTAssertLessThan(collapsing.mascotScale, 0.5)
        XCTAssertGreaterThan(collapsing.eyesOpacity, 0.5)
        XCTAssertEqual(collapsing.dots.map(\.opacity), [0, 0, 0])
        XCTAssertEqual(becomingDot.eyesOpacity, 0)
        XCTAssertGreaterThan(becomingDot.dots[1].opacity, 0)
        XCTAssertEqual(becomingDot.dots[1].offsetX, 0)
        XCTAssertEqual(becomingDot.dots[0].opacity, 0)
        XCTAssertEqual(becomingDot.dots[2].opacity, 0)
    }

    func testReducedMotionKeepsThreeVisibleEvenlySpacedDots() {
        let still = BotLoadingMotion.frame(progress: 1, elapsed: 0, reduceMotion: true)
        let later = BotLoadingMotion.frame(progress: 1, elapsed: 0.36, reduceMotion: true, mascotOffsetY: -0.1)

        XCTAssertEqual(still, later)
        XCTAssertEqual(still.mascotOpacity, 0)
        XCTAssertEqual(still.dots.map(\.offsetY), [0, 0, 0])
        XCTAssertEqual(still.dots.map(\.scale), [1, 1, 1])
        XCTAssertEqual(still.dots.map(\.opacity), [1, 1, 1])
        XCTAssertLessThan(still.dots[0].offsetX, 0)
        XCTAssertEqual(still.dots[1].offsetX, 0)
        XCTAssertEqual(still.dots[2].offsetX, -still.dots[0].offsetX)
    }

    func testHopLiftsDuringContractionThenSettlesBeforeTheLoop() {
        let rise = BotLoadingMotion.hopOffset(transitionProgress: 0.20, contraction: 1)
        let peak = BotLoadingMotion.hopOffset(transitionProgress: 0.42, contraction: 1)
        let descent = BotLoadingMotion.hopOffset(transitionProgress: 0.70, contraction: 1)
        let partial = BotLoadingMotion.hopOffset(transitionProgress: 0.42, contraction: 0.35)

        XCTAssertEqual(BotLoadingMotion.hopOffset(transitionProgress: 0, contraction: 1), 0)
        XCTAssertLessThan(rise, 0)
        XCTAssertEqual(peak, -0.14, accuracy: 1e-12)
        XCTAssertGreaterThan(rise, peak)
        XCTAssertLessThan(descent, 0)
        XCTAssertGreaterThan(descent, peak)
        XCTAssertLessThan(partial, 0)
        XCTAssertGreaterThan(partial, peak)
        XCTAssertEqual(BotLoadingMotion.hopOffset(transitionProgress: 0.94, contraction: 1), 0, accuracy: 1e-12)
        XCTAssertEqual(BotLoadingMotion.hopOffset(transitionProgress: 1, contraction: 1), 0)
    }

    func testHopIgnoresExpansionAndInvalidInputs() {
        XCTAssertEqual(BotLoadingMotion.hopOffset(transitionProgress: 0.42, contraction: -1), 0)
        XCTAssertEqual(BotLoadingMotion.hopOffset(transitionProgress: 0.42, contraction: 0), 0)
        XCTAssertEqual(BotLoadingMotion.hopOffset(transitionProgress: .nan, contraction: 1), 0)
        XCTAssertEqual(BotLoadingMotion.hopOffset(transitionProgress: 0.42, contraction: .infinity), 0)
    }

    func testYawCompletesOneTurnDuringContraction() {
        let angles = [0.06, 0.22, 0.38, 0.54, 0.70].map {
            BotLoadingMotion.yawAngle(transitionProgress: $0, contraction: 1)
        }

        XCTAssertEqual(angles[0], 0)
        XCTAssertTrue(zip(angles, angles.dropFirst()).allSatisfy { $0.0 < $0.1 })
        XCTAssertEqual(angles[2], 180, accuracy: 1e-12)
        XCTAssertEqual(angles[4], 360, accuracy: 1e-12)
        XCTAssertEqual(BotLoadingMotion.yawAngle(transitionProgress: 1, contraction: 1), 360)
    }

    func testYawScalesWithRemainingContractionAndSkipsExpansion() {
        XCTAssertEqual(BotLoadingMotion.yawAngle(transitionProgress: 0.70, contraction: 0.4), 144, accuracy: 1e-12)
        XCTAssertEqual(BotLoadingMotion.yawAngle(transitionProgress: 0.38, contraction: -0.5), 0)
        XCTAssertEqual(BotLoadingMotion.yawAngle(transitionProgress: 0.38, contraction: 0), 0)
        XCTAssertEqual(BotLoadingMotion.yawAngle(transitionProgress: .nan, contraction: 1), 0)
        XCTAssertEqual(BotLoadingMotion.yawAngle(transitionProgress: 0.38, contraction: .infinity), 0)
    }

    func testTurnNarrowsTheProfileAndShowsOnlyTheNearEye() {
        let lookingRight = BotTurn(degrees: 90)
        let lookingLeft = BotTurn(degrees: 270)
        let nearRight = lookingRight.eye(at: -0.145)
        let nearLeft = lookingLeft.eye(at: 0.145)

        XCTAssertEqual(lookingRight.widthScale, lookingLeft.widthScale, accuracy: 1e-12)
        XCTAssertTrue((0.4...0.6).contains(lookingRight.widthScale))
        XCTAssertGreaterThan(nearRight.offsetX, 0)
        XCTAssertEqual(nearRight.offsetX, -nearLeft.offsetX, accuracy: 1e-12)
        XCTAssertGreaterThan(nearRight.opacity, 0.5)
        XCTAssertEqual(nearRight.opacity, nearLeft.opacity, accuracy: 1e-12)
        XCTAssertLessThan(nearRight.widthScale, 0.5)
        XCTAssertEqual(nearRight.widthScale, nearLeft.widthScale, accuracy: 1e-12)
        XCTAssertEqual(lookingRight.eye(at: 0.145).opacity, 0)
        XCTAssertEqual(lookingLeft.eye(at: -0.145).opacity, 0)
    }

    func testTurnShadesTheBackAndReturnsToTheOriginalFace() {
        let front = BotTurn.front
        let back = BotTurn(degrees: 180)

        XCTAssertEqual(front, BotTurn(degrees: 0))
        XCTAssertEqual(front, BotTurn(degrees: 360))
        XCTAssertEqual(front, BotTurn(degrees: .nan))
        XCTAssertEqual(front.widthScale, 1)
        XCTAssertEqual(front.backShade, 0)
        XCTAssertEqual(back.widthScale, 1, accuracy: 1e-12)
        XCTAssertTrue((0.1...0.2).contains(back.backShade))

        for offset in [-0.145, 0.145] {
            XCTAssertEqual(front.eye(at: offset), BotEyeProjection(offsetX: offset, widthScale: 1, opacity: 1))
            XCTAssertEqual(back.eye(at: offset).opacity, 0)
        }
    }

    func testReassemblyTurnsSlightlyAfterGatheringAndSettlesFacingForward() {
        let dots = BotLoadingMotion.frame(progress: 1, elapsed: 0.36, reduceMotion: false)
        let gathering = BotLoadingMotion.reassembly(progress: 0.29, from: dots)
        let turning = BotLoadingMotion.reassembly(progress: 0.60, from: dots)
        let settling = BotLoadingMotion.reassembly(progress: 0.82, from: dots)

        XCTAssertEqual(gathering.bodyYaw, 0)
        XCTAssertEqual(turning.bodyYaw, 24, accuracy: 1e-12)
        XCTAssertGreaterThan(settling.bodyYaw, 0)
        XCTAssertLessThan(settling.bodyYaw, turning.bodyYaw)
        XCTAssertEqual(BotLoadingMotion.reassembly(progress: 0.96, from: dots).bodyYaw, 0, accuracy: 1e-12)
        XCTAssertEqual(turning.interpolated(to: dots, progress: 0.5).bodyYaw, 12, accuracy: 1e-12)
    }

    func testOnlyTheCenterDotFollowsTheMascotDuringTheCrossfade() {
        let level = BotLoadingMotion.frame(progress: 0.85, elapsed: 0.82, reduceMotion: false)
        let lift = -0.08
        let raised = BotLoadingMotion.frame(progress: 0.85, elapsed: 0.82, reduceMotion: false, mascotOffsetY: lift)

        XCTAssertGreaterThan(raised.mascotOpacity, 0)
        XCTAssertGreaterThan(raised.dots[1].opacity, 0)
        XCTAssertEqual(raised.dots[0], level.dots[0])
        XCTAssertEqual(raised.dots[1].offsetY, level.dots[1].offsetY + lift, accuracy: 1e-12)
        XCTAssertEqual(raised.dots[2], level.dots[2])
    }

    func testReassemblyGathersLiveDotsBeforeTheMascotOpensItsEyes() {
        let source = BotLoadingMotion.frame(progress: 1, elapsed: 0.36, reduceMotion: false)
        let gathering = BotLoadingMotion.reassembly(progress: 0.13, from: source)
        let merged = BotLoadingMotion.reassembly(progress: 0.31, from: source)
        let opening = BotLoadingMotion.reassembly(progress: 0.58, from: source)

        XCTAssertEqual(BotLoadingMotion.reassembly(progress: 0, from: source), source)
        for side in [0, 2] {
            XCTAssertLessThan(abs(gathering.dots[side].offsetX), abs(source.dots[side].offsetX))
            XCTAssertEqual(gathering.dots[side].opacity, source.dots[side].opacity)
            XCTAssertEqual(merged.dots[side].opacity, 0)
        }
        XCTAssertEqual(gathering.mascotOpacity, 0)
        XCTAssertGreaterThan(merged.mascotOpacity, 0)
        XCTAssertGreaterThan(merged.dots[1].opacity, 0)
        XCTAssertEqual(merged.eyesOpacity, 0)
        XCTAssertGreaterThan(opening.mascotScale, 0.55)
        XCTAssertTrue((0..<1).contains(opening.eyesOpacity) && opening.eyesOpacity > 0)
        XCTAssertLessThan(opening.eyeOpenness, 1)
    }

    func testReassemblySettlesAndInterruptedFramesBlendFromTheirExactAppearance() {
        let dots = BotLoadingMotion.frame(progress: 1, elapsed: 0.20, reduceMotion: false)
        let rebound = BotLoadingMotion.reassembly(progress: 0.80, from: dots)
        let settled = BotLoadingMotion.reassembly(progress: 1, from: dots)

        XCTAssertTrue((1...1.04).contains(rebound.mascotScale))
        XCTAssertGreaterThan(rebound.mascotScale, settled.mascotScale)
        XCTAssertEqual(settled, BotLoadingMotion.mascotFrame)

        XCTAssertEqual(rebound.interpolated(to: dots, progress: 0), rebound)
        XCTAssertEqual(rebound.interpolated(to: dots, progress: 1), dots)
        let halfway = rebound.interpolated(to: dots, progress: 0.5)
        XCTAssertEqual(halfway.mascotScale, (rebound.mascotScale + dots.mascotScale) / 2, accuracy: 1e-12)
        XCTAssertEqual(halfway.dots[0].opacity, dots.dots[0].opacity / 2, accuracy: 1e-12)
    }

    func testLoadingPulseMovesFromLeftToRightAndEveryDotStaysVisible() {
        for (index, time) in [0.20, 0.36, 0.52].enumerated() {
            let dots = BotLoadingMotion.frame(progress: 1, elapsed: time, reduceMotion: false).dots
            XCTAssertEqual(dots.min(by: { $0.offsetY < $1.offsetY }), dots[index])
            XCTAssertGreaterThan(dots[index].scale, 1)
            XCTAssertTrue(dots.allSatisfy { $0.opacity >= 0.70 })

            let nextCycle = BotLoadingMotion.frame(progress: 1, elapsed: time + 1.18, reduceMotion: false)
            XCTAssertEqual(dots[index].offsetY, nextCycle.dots[index].offsetY, accuracy: 1e-12)
        }
    }

    func testNonFiniteAndOutOfRangeLoadingInputsFallBackSafely() {
        let mascot = BotLoadingMotion.frame(progress: 0, elapsed: 0, reduceMotion: false)
        let loading = BotLoadingMotion.frame(progress: 1, elapsed: 0, reduceMotion: false)

        XCTAssertEqual(BotLoadingMotion.frame(progress: .nan, elapsed: 1, reduceMotion: false), mascot)
        XCTAssertEqual(BotLoadingMotion.frame(progress: -1, elapsed: 1, reduceMotion: false), mascot)
        XCTAssertEqual(BotLoadingMotion.frame(progress: 2, elapsed: .infinity, reduceMotion: false), loading)
    }
}
