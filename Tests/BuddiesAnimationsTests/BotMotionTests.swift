import XCTest
@testable import BuddiesAnimations

final class BotMotionTests: XCTestCase {
    private var blinkTime: Double {
        let traits = BuddyTraits(seed: "")
        return traits.blink * 0.93 - traits.phase * 7
    }

    func testGazeClampsEachCoordinate() {
        XCTAssertEqual(BotGaze(x: 2, y: -2), BotGaze(x: 1, y: -1))
        XCTAssertEqual(BotGaze(x: .infinity, y: .nan), .center)
    }

    func testBlinkStartsWithOpenEyesAndFollowsTheSeed() {
        let traits = BuddyTraits(seed: "")
        XCTAssertFalse(traits.doubleBlink)
        XCTAssertEqual(pose(.idle, at: 0).eyeOpen, 1)
        XCTAssertLessThan(pose(.idle, at: blinkTime).eyeOpen, 0.2)
        XCTAssertEqual(pose(.idle, at: blinkTime, phase: .pi / 2).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: blinkTime + 0.2).eyeOpen, 1)
        XCTAssertLessThan(pose(.idle, at: blinkTime + traits.blink).eyeOpen, 0.2)

        let double = BuddyTraits(seed: "alpha")
        XCTAssertTrue(double.doubleBlink)
        func openness(at fraction: Double) -> Double {
            pose(.idle, at: double.blink * fraction - double.phase * 7, traits: double).eyeOpen
        }
        XCTAssertLessThan(openness(at: 0.865), 0.2)
        XCTAssertEqual(openness(at: 0.91), 1)
        XCTAssertLessThan(openness(at: 0.955), 0.2)
    }

    func testZeroIdleMotionKeepsBodyStillAndAllowsExplicitGestures() {
        for state in [BotState.idle, .resting] {
            for expression in [BotExpression.automatic, .surprised] {
                let stationary = pose(state, at: 0, reduceMotion: true, expression: expression)
                XCTAssertEqual(pose(state, at: 0.43, expression: expression, idleMotion: 0), stationary)
                XCTAssertEqual(pose(state, at: 2.50, expression: expression, idleMotion: 0, blinkSpeed: 0), stationary)
            }
        }

        let stationary = pose(.idle, at: 2.50, idleMotion: 0, blinkSpeed: 0)
        XCTAssertLessThan(BotMotion.apply(.blink, to: stationary, elapsed: 0.08).eyeOpen, stationary.eyeOpen)
    }

    func testIdleMotionScalesBreathingAccessoryAndGaze() {
        for state in [BotState.idle, .resting] {
            let stationary = pose(state, at: 0.43, idleMotion: 0)
            let gentle = pose(state, at: 0.43, idleMotion: 0.25)
            let regular = pose(state, at: 0.43, idleMotion: 0.50)
            let lively = pose(state, at: 0.43, idleMotion: 1)

            XCTAssertLessThan(abs(gentle.scaleY - stationary.scaleY), abs(regular.scaleY - stationary.scaleY))
            XCTAssertEqual(lively.scaleY - stationary.scaleY, 3 * (regular.scaleY - stationary.scaleY), accuracy: 1e-12)
            XCTAssertEqual(lively.accessoryRotation, 3 * regular.accessoryRotation, accuracy: 1e-12)
        }

        let traits = BuddyTraits(seed: "")
        let glance = traits.glance * 0.48 - traits.phase * 10
        XCTAssertEqual(pose(.idle, at: glance).gazeX * 0.12, -0.035, accuracy: 1e-12)
        XCTAssertLessThan(abs(pose(.idle, at: glance, idleMotion: 0.25).gazeX), abs(pose(.idle, at: glance).gazeX))
    }

    func testEachSeedHasItsOwnTiltAndBreathingClock() {
        for style in BotStyle.presets {
            let traits = style.traits
            let time = 2.5 * traits.breath - traits.phase * 10
            let idle = pose(.idle, at: time, traits: traits)
            XCTAssertEqual(idle.rotation, traits.tilt)
            XCTAssertEqual(idle.scaleX, 0.994, accuracy: 1e-8)
            XCTAssertEqual(idle.scaleY, 1.02, accuracy: 1e-8)
            XCTAssertEqual(pose(.listening, at: time, traits: traits).rotation, traits.tilt + 3 * traits.side)
            XCTAssertEqual(pose(.offline, at: time, traits: traits).accessoryRotation, 32 * traits.side)
        }
    }

    func testAutomaticBlinkSpeedChangesCadenceIndependentlyOfIdleMotion() {
        let standardBlink = pose(.idle, at: blinkTime).eyeOpen
        XCTAssertLessThan(standardBlink, 0.2)
        XCTAssertEqual(pose(.idle, at: blinkTime / 2).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: blinkTime / 2, idleMotion: 0, blinkSpeed: 2).eyeOpen, standardBlink)
        XCTAssertEqual(pose(.idle, at: blinkTime * 2, idleMotion: 1, blinkSpeed: 0.5).eyeOpen, standardBlink)

        let noBlink = pose(.idle, at: blinkTime, blinkSpeed: 0)
        let blink = pose(.idle, at: blinkTime)
        XCTAssertEqual(noBlink.eyeOpen, 1)
        XCTAssertEqual(noBlink.offsetY, blink.offsetY)
        XCTAssertEqual(noBlink.rotation, blink.rotation)
        XCTAssertEqual(noBlink.gazeX, blink.gazeX)
    }

    func testAutomaticBlinkUsesSuppliedTimeAndRespectsSleepAndReducedMotion() {
        XCTAssertLessThan(pose(.idle, at: 0, blinkSpeed: 2, blinkElapsed: blinkTime).eyeOpen, 0.2)
        XCTAssertEqual(pose(.idle, at: blinkTime / 2, blinkSpeed: 2, blinkElapsed: 0).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: blinkTime, blinkSpeed: 0, blinkElapsed: blinkTime).eyeOpen, 1)
        XCTAssertEqual(pose(.idle, at: blinkTime / 2, reduceMotion: true, blinkSpeed: 2, blinkElapsed: blinkTime).eyeOpen, 1)
        XCTAssertEqual(pose(.resting, at: blinkTime / 2, blinkSpeed: 2).eyeOpen, pose(.resting, at: 0).eyeOpen)
        XCTAssertEqual(pose(.idle, at: blinkTime / 2, expression: .sleepy, blinkSpeed: 2).eyeOpen, pose(.idle, at: 0, expression: .sleepy).eyeOpen)
    }

    func testAutomaticBlinkSpeedClampsAndFallsBackToDefault() {
        XCTAssertEqual(pose(.idle, at: blinkTime, blinkSpeed: -1), pose(.idle, at: blinkTime, blinkSpeed: 0))
        XCTAssertEqual(pose(.idle, at: blinkTime / 2, blinkSpeed: 3), pose(.idle, at: blinkTime / 2, blinkSpeed: 2))
        XCTAssertEqual(pose(.idle, at: blinkTime, blinkSpeed: .nan), pose(.idle, at: blinkTime))
        XCTAssertEqual(pose(.idle, at: blinkTime, blinkSpeed: .infinity), pose(.idle, at: blinkTime))
    }

    func testBlinkClockKeepsItsPhaseAcrossSpeedChangesAndPause() {
        var clock = BotBlinkClock(speed: 1)
        XCTAssertEqual(clock.elapsed(at: 2), 2)

        clock.setSpeed(2, at: 2)
        XCTAssertEqual(clock.elapsed(at: 2), 2)
        XCTAssertEqual(clock.elapsed(at: 2.5), 3)

        clock.setSpeed(0, at: 2.5)
        XCTAssertEqual(clock.elapsed(at: 4), 3)

        clock.setSpeed(0.5, at: 4)
        XCTAssertEqual(clock.elapsed(at: 4), 3)
        XCTAssertEqual(clock.elapsed(at: 6), 4)

        clock.setSpeed(.nan, at: 6)
        XCTAssertEqual(clock.speed, 1)
        XCTAssertEqual(clock.elapsed(at: 7), 5)
    }

    func testIdleMotionClampsAndFallsBackToDefault() {
        let sampleTime = 0.43
        let defaultPose = BotMotion.pose(for: .idle, elapsed: sampleTime, phase: 0, intensity: 0.6, reduceMotion: false)

        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: -1), pose(.idle, at: sampleTime, idleMotion: 0))
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: 2), pose(.idle, at: sampleTime, idleMotion: 1))
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: 0.5), defaultPose)
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: .nan), defaultPose)
        XCTAssertEqual(pose(.idle, at: sampleTime, idleMotion: .infinity), defaultPose)
    }

    func testIdleMotionDoesNotAffectOtherStatesOrOverrideReducedMotion() {
        for state in BotState.allCases where state != .idle && state != .resting {
            XCTAssertEqual(pose(state, at: 2.50, idleMotion: 0), pose(state, at: 2.50, idleMotion: 1))
        }

        for state in [BotState.idle, .resting] {
            XCTAssertEqual(pose(state, at: 0, idleMotion: 0), pose(state, at: 2.50, reduceMotion: true, idleMotion: 1))
        }
    }

    func testThinkingAndListeningLookInDifferentDirections() {
        let thinking = pose(.thinking, at: 0.85)
        let listening = pose(.listening, at: 0.20)
        XCTAssertGreaterThan(listening.gazeY, 0)
        XCTAssertLessThan(thinking.gazeY, 0)
        XCTAssertLessThan(thinking.eyeOpen, listening.eyeOpen)
        XCTAssertGreaterThan(thinking.sheenProgress, 0)
        XCTAssertEqual(listening.sheenProgress, 0)
        XCTAssertEqual(pose(.thinking, at: 2.6).sheenProgress, 0)
    }

    func testWorkingHopsTwiceAndTheAccessoryFollowsThrough() {
        XCTAssertEqual(pose(.working, at: 0.25 * 1.5).offsetY, -0.085, accuracy: 1e-8)
        XCTAssertEqual(pose(.working, at: 0.54 * 1.5).offsetY, -0.04, accuracy: 1e-8)
        XCTAssertEqual(pose(.working, at: 1.4).offsetY, 0)
        XCTAssertEqual(pose(.working, at: 1.5 + 0.25 * 1.5).offsetY, -0.085, accuracy: 1e-8)
        let rising = pose(.working, at: 0.20 * 1.5)
        XCTAssertEqual(rising.accessoryRotation, -14, accuracy: 1e-8)
        XCTAssertEqual(rising.accessoryScaleY, 0.92, accuracy: 1e-8)
        XCTAssertGreaterThan(rising.sheenProgress, 0)
        XCTAssertLessThan(rising.gazeX, 0)
        XCTAssertGreaterThan(pose(.working, at: 1.5).gazeX, 0)
    }

    func testWaitingPerksUpThenBobsAndGlows() {
        XCTAssertLessThan(pose(.waiting, at: 0.48 * 0.68).offsetY, 0)
        XCTAssertEqual(pose(.waiting, at: 1).offsetY, 0)
        XCTAssertLessThan(pose(.waiting, at: 0.68 + 0.65 * 2.4).offsetY, 0)
        let low = pose(.waiting, at: 0)
        let high = pose(.waiting, at: 1.2)
        XCTAssertGreaterThan(high.glowOpacity, low.glowOpacity)
        XCTAssertGreaterThan(high.glowScale, low.glowScale)
        XCTAssertEqual(pose(.waiting, at: 0, reduceMotion: true).glowOpacity, 1)
    }

    func testCompletionAndErrorReactOnceWhenEnteringTheState() {
        let peak = 1.2 * 0.46
        let done = BotMotion.pose(
            for: .done, elapsed: 40, phase: 0, intensity: 1, reduceMotion: false, stateElapsed: peak
        )
        XCTAssertEqual(done.offsetY, -0.18, accuracy: 1e-8)
        XCTAssertEqual(done.eyeArch, 1)
        XCTAssertEqual(pose(.done, at: peak + 1.2).offsetY, 0)

        let initial = pose(.error, at: 0.12 * 0.52)
        XCTAssertLessThan(initial.offsetX, 0)
        XCTAssertGreaterThan(pose(.error, at: 0.26 * 0.52).offsetX, 0)
        XCTAssertEqual(pose(.error, at: 0.75).offsetX, 0)
        XCTAssertLessThan(initial.eyeOpen, 0.5)
    }

    func testClosedEyesAndExpressionOverrideSurviveReducedMotion() {
        for state in [BotState.done, .offline] {
            let still = pose(state, at: 0, reduceMotion: true)
            XCTAssertEqual(still.eyeArch, state == .done ? 1 : -1)
            XCTAssertEqual(pose(state, at: blinkTime).eyeOpen, still.eyeOpen)
            XCTAssertEqual(pose(state, at: 0, reduceMotion: true, expression: .neutral).eyeArch, 0)
        }
    }

    func testAccessoryAndHaloSettleDuringLoading() {
        let waiting = pose(.waiting, at: 0.43)
        let loading = pose(.loading, at: 0.07)
        let halfway = waiting.interpolated(to: loading, progress: 0.5)
        XCTAssertEqual(loading, BotPose(loadingProgress: 1))
        XCTAssertEqual(halfway.accessoryRotation, waiting.accessoryRotation / 2)
        XCTAssertEqual(halfway.glowOpacity, waiting.glowOpacity / 2)
    }

    func testSpeechMovementRespondsToIntensity() {
        let quiet = pose(.speaking, at: 0.20, intensity: 0)
        let loud = pose(.speaking, at: 0.20, intensity: 1)
        XCTAssertEqual(quiet, pose(.speaking, at: 0.80, intensity: 0))
        XCTAssertGreaterThan(loud.glowOpacity, quiet.glowOpacity)
        XCTAssertGreaterThan(loud.scaleY, quiet.scaleY)
        XCTAssertEqual(loud, pose(.speaking, at: 0.20, intensity: 2))
    }

    func testReducedMotionKeepsStatePosesStaticAndDistinct() {
        let states = BotState.allCases
        let stillPoses = states.map { pose($0, at: 0, reduceMotion: true) }
        let laterPoses = states.map { pose($0, at: 2.50, phase: 3, intensity: 1, reduceMotion: true) }
        XCTAssertEqual(stillPoses, laterPoses)
        for (index, pose) in stillPoses.enumerated() {
            XCTAssertFalse(stillPoses.prefix(index).contains(pose))
        }
    }

    func testTransitionPreservesItsEndpoints() {
        let start = pose(.idle, at: 0)
        let end = pose(.thinking, at: 0)
        XCTAssertEqual(start.interpolated(to: end, progress: -1), start)
        XCTAssertEqual(start.interpolated(to: end, progress: 2), end)
        XCTAssertEqual(
            start.interpolated(to: end, progress: 0.5).rotation,
            (start.rotation + end.rotation) / 2,
            accuracy: .ulpOfOne
        )
    }

    func testExpressionsChangeEyesWithoutChangingBodyMotion() {
        let automatic = BotMotion.pose(
            for: .speaking,
            elapsed: 0.18,
            phase: 0,
            intensity: 0.6,
            reduceMotion: false
        )
        let joyful = pose(.speaking, at: 0.18, expression: .joyful)
        XCTAssertEqual(automatic, pose(.speaking, at: 0.18, expression: .automatic))
        XCTAssertEqual(joyful.offsetX, automatic.offsetX)
        XCTAssertEqual(joyful.offsetY, automatic.offsetY)
        XCTAssertEqual(joyful.scaleX, automatic.scaleX)
        XCTAssertEqual(joyful.scaleY, automatic.scaleY)
        XCTAssertEqual(joyful.rotation, automatic.rotation)
        XCTAssertGreaterThan(joyful.eyeArch, 0)
        XCTAssertLessThan(joyful.eyeOpen, automatic.eyeOpen)
        XCTAssertLessThan(pose(.idle, at: blinkTime, expression: .joyful).eyeOpen, joyful.eyeOpen)
    }

    func testExplicitExpressionsRemainDistinctWithReducedMotion() {
        let expressions = BotExpression.allCases.filter { $0 != .automatic }
        let initial = expressions.map { pose(.idle, at: 0, reduceMotion: true, expression: $0) }
        let later = expressions.map { pose(.idle, at: 2.50, reduceMotion: true, expression: $0) }
        XCTAssertEqual(initial, later)
        for (index, pose) in initial.enumerated() {
            XCTAssertFalse(initial.prefix(index).contains(pose))
        }
    }

    func testEyeActionsReturnToCurrentPose() {
        for animation in BotEyeAnimation.allCases {
            let initial = pose(.happy, at: 0)
            let later = pose(.happy, at: 1.30)
            XCTAssertEqual(BotMotion.apply(animation, to: initial, elapsed: -0.10), initial)
            XCTAssertNotEqual(BotMotion.apply(animation, to: initial, elapsed: 0.12), initial)
            XCTAssertEqual(BotMotion.apply(animation, to: later, elapsed: 1.30), later)
        }
    }

    func testWinkMovesOnlyTheRequestedEye() {
        let baseline = pose(.idle, at: 0, expression: .skeptical)
        let leftWink = BotMotion.apply(.winkLeft, to: baseline, elapsed: 0.15)
        let rightWink = BotMotion.apply(.winkRight, to: baseline, elapsed: 0.15)

        XCTAssertLessThan(leftWink.leftEyeOpen, baseline.leftEyeOpen)
        XCTAssertEqual(leftWink.rightEyeOpen, baseline.rightEyeOpen)
        XCTAssertEqual(rightWink.leftEyeOpen, baseline.leftEyeOpen)
        XCTAssertLessThan(rightWink.rightEyeOpen, baseline.rightEyeOpen)
    }

    func testInterruptedWinkCarriesItsVisibleEffectIntoTheNextGesture() {
        let baseline = pose(.thinking, at: 0.3, blinkSpeed: 0)
        let source = BotMotion.eyeGesture(for: .winkLeft, elapsed: 0.15)
        let visible = BotMotion.applyingEyeGesture(source, to: baseline)
        let retargeted = BotMotion.eyeGesture(for: .winkRight, elapsed: 0, from: source)
        let halfway = BotMotion.eyeGesture(for: .winkRight, elapsed: 0.07, from: source)
        let cancelled = BotMotion.eyeGesture(for: nil, elapsed: 0.14, from: source)

        XCTAssertEqual(BotMotion.applyingEyeGesture(retargeted, to: baseline), visible)
        XCTAssertGreaterThan(halfway.leftEyeOpen, source.leftEyeOpen)
        XCTAssertLessThan(halfway.leftEyeOpen, 1)
        XCTAssertLessThan(halfway.rightEyeOpen, 1)
        XCTAssertEqual(BotMotion.applyingEyeGesture(cancelled, to: baseline), baseline)
    }

    func testDoubleBlinkOpensBetweenClosures() {
        let baseline = pose(.idle, at: 0)
        XCTAssertLessThan(BotMotion.apply(.doubleBlink, to: baseline, elapsed: 0.08).eyeOpen, 0.2)
        XCTAssertEqual(BotMotion.apply(.doubleBlink, to: baseline, elapsed: 0.24).eyeOpen, 1)
        XCTAssertLessThan(BotMotion.apply(.doubleBlink, to: baseline, elapsed: 0.33).eyeOpen, 0.2)
    }

    func testGazeGesturesTemporarilyTakeOverGaze() {
        let baseline = pose(.idle, at: 0)
        let left = BotMotion.apply(.lookAround, to: baseline, elapsed: 0.27)
        let right = BotMotion.apply(.lookAround, to: baseline, elapsed: 0.81)
        let upward = BotMotion.apply(.eyeRoll, to: baseline, elapsed: 0.41)

        XCTAssertLessThan(left.gazeX, -0.5)
        XCTAssertGreaterThan(right.gazeX, 0.5)
        XCTAssertLessThan(upward.gazeY, -0.8)
        XCTAssertEqual(left.eyeGazeWeight, 0)
        XCTAssertEqual(upward.eyeGazeWeight, 0)
    }

    func testSadSlumpsAndSighs() {
        let neutral = pose(.idle, at: 0, blinkSpeed: 0)
        let samples = stride(from: 0.0, to: 4.6, by: 0.05).map { pose(.sad, at: $0, blinkSpeed: 0) }
        XCTAssertTrue(samples.allSatisfy { $0.offsetY > neutral.offsetY && $0.gazeY > 0.2 })
        XCTAssertTrue(samples.allSatisfy { $0.eyeOpen < neutral.eyeOpen })
        // The sigh lifts the body, then lets it sink lower than before.
        let heights = samples.map(\.offsetY)
        XCTAssertLessThan(heights.min()!, samples[0].offsetY)
        XCTAssertGreaterThan(heights.max()!, samples[0].offsetY)
    }

    func testSurprisedStartlesThenSettles() {
        let jolt = pose(.surprised, at: 0.10, blinkSpeed: 0)
        let settled = pose(.surprised, at: 2.0, blinkSpeed: 0)
        let neutral = pose(.idle, at: 0, blinkSpeed: 0)
        XCTAssertLessThan(jolt.offsetY, settled.offsetY)
        XCTAssertGreaterThan(jolt.eyeOpen, settled.eyeOpen)
        XCTAssertGreaterThan(settled.eyeOpen, neutral.eyeOpen)
        XCTAssertGreaterThan(settled.scaleY, neutral.scaleY)
        XCTAssertEqual(pose(.surprised, at: 2.9, blinkSpeed: 0), settled)
    }

    func testSurprisedReactionUsesTimeSinceEnteringTheState() {
        let initial = BotMotion.pose(
            for: .surprised, elapsed: 0.14, phase: 0,
            intensity: 1, reduceMotion: false, blinkSpeed: 0
        )
        let enteredLater = BotMotion.pose(
            for: .surprised, elapsed: 23, phase: 1.7,
            intensity: 1, reduceMotion: false, blinkSpeed: 0, stateElapsed: 0.14
        )
        XCTAssertEqual(enteredLater, initial)
    }

    func testReadingSweepsEachLineThenReturnsToTheNextOne() {
        let samples = stride(from: 0.0, to: 1.88, by: 0.02).map { pose(.reading, at: $0, blinkSpeed: 0) }
        let horizontal = samples.map(\.gazeX)
        XCTAssertLessThan(horizontal.first!, -0.6)
        XCTAssertGreaterThan(horizontal.max()!, 0.6)
        // Within a line the eyes only move rightward.
        for (previous, next) in zip(horizontal, horizontal.dropFirst()) {
            XCTAssertGreaterThanOrEqual(next, previous - 1e-9)
        }
        XCTAssertTrue(samples.allSatisfy { $0.gazeY > 0 }, "Reading looks down at the text")

        let firstLine = pose(.reading, at: 0.5, blinkSpeed: 0)
        let secondLine = pose(.reading, at: 2.8, blinkSpeed: 0)
        XCTAssertGreaterThan(secondLine.gazeY, firstLine.gazeY)
        XCTAssertLessThan(pose(.reading, at: 2.3, blinkSpeed: 0).gazeX, -0.6)
    }

    func testReadingIsContinuousAcrossLinesAndPages() {
        var previous = pose(.reading, at: 0, blinkSpeed: 0)
        for step in 1...1200 {
            let next = pose(.reading, at: Double(step) / 100, blinkSpeed: 0)
            XCTAssertLessThan(abs(next.gazeX - previous.gazeX), 0.3)
            XCTAssertLessThan(abs(next.gazeY - previous.gazeY), 0.15)
            previous = next
        }
    }

    private func pose(
        _ state: BotState,
        at elapsed: TimeInterval,
        phase: Double = 0,
        intensity: Double = 0.6,
        reduceMotion: Bool = false,
        expression: BotExpression = .automatic,
        idleMotion: Double = 0.5,
        blinkSpeed: Double = 1,
        blinkElapsed: TimeInterval? = nil,
        traits: BuddyTraits = BuddyTraits(seed: "")
    ) -> BotPose {
        BotMotion.pose(
            for: state,
            elapsed: elapsed,
            phase: phase,
            intensity: intensity,
            reduceMotion: reduceMotion,
            expression: expression,
            idleMotion: idleMotion,
            blinkSpeed: blinkSpeed,
            blinkElapsed: blinkElapsed,
            traits: traits
        )
    }
}
