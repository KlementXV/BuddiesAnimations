import SwiftUI

/// The activity expressed by a bot.
public enum BotState: String, CaseIterable, Sendable {
    case idle
    case listening
    case thinking
    /// Two quick hops while scanning from side to side.
    case working
    /// A warm glow and a bounce to ask for attention.
    case waiting
    case speaking
    /// A single joyful leap, then smiling eyes and a gentle sway.
    case done
    /// A shiver, then a worried slump.
    case error
    /// Desaturated and asleep, breathing slowly.
    case offline
    /// Eyes sweep along lines of text, then jump back to start the next one.
    case reading
    case happy
    /// Slumped and droopy, with slow sighs.
    case sad
    /// Startles on entry, then holds a stretched pose with wide eyes.
    case surprised
    case resting
    /// Collapse into a looping three-dot activity indicator.
    case loading
}

/// An eye expression that can accompany any body animation.
public enum BotExpression: String, CaseIterable, Sendable {
    /// Use the expression associated with the current `BotState`.
    case automatic
    case neutral
    case joyful
    case surprised
    case skeptical
    case focused
    case sleepy
    case sad
}

/// A short eye movement that returns to the current expression after playing.
public enum BotEyeAnimation: String, CaseIterable, Sendable {
    case blink
    case doubleBlink
    /// Close the eye on the viewer's left.
    case winkLeft
    /// Close the eye on the viewer's right.
    case winkRight
    case lookAround
    case eyeRoll

    /// Playback length in seconds.
    public var duration: TimeInterval {
        switch self {
        case .blink: 0.225
        case .doubleBlink: 0.475
        case .winkLeft, .winkRight: 0.42
        case .lookAround: 1.08
        case .eyeRoll: 0.82
        }
    }
}

/// A request to play an eye animation once. Use a new action to replay it.
public struct BotEyeAction: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let animation: BotEyeAnimation

    public init(_ animation: BotEyeAnimation, id: UUID = UUID()) {
        self.id = id
        self.animation = animation
    }
}

/// A manually sampled frame of the supplied eye and body actions.
public struct BotAnimationPreview: Equatable, Sendable {
    public let elapsed: TimeInterval

    public init(elapsed: TimeInterval) {
        self.elapsed = elapsed.isFinite ? max(0, elapsed) : 0
    }
}

/// A point for a bot to look at, independent of the view's size.
public struct BotGaze: Equatable, Sendable {
    /// Horizontal direction from −1 (left) to 1 (right).
    public let x: Double
    /// Vertical direction from −1 (up) to 1 (down).
    public let y: Double

    /// Clamps each coordinate to its supported range. Non-finite values resolve to zero.
    public init(x: Double, y: Double) {
        self.x = x.isFinite ? min(max(x, -1), 1) : 0
        self.y = y.isFinite ? min(max(y, -1), 1) : 0
    }

    public static let center = Self(x: 0, y: 0)
}

struct BotPose: Equatable {
    var offsetX = 0.0
    var offsetY = 0.0
    var scaleX = 1.0
    var scaleY = 1.0
    var rotation = 0.0
    var gazeX = 0.0
    var gazeY = 0.0
    var eyeOpen = 1.0
    var eyeWidth = 1.0
    var eyeTilt = 0.0
    var leftEyeOpen = 1.0
    var rightEyeOpen = 1.0
    var leftEyeTilt = 0.0
    var rightEyeTilt = 0.0
    var leftEyeOffsetY = 0.0
    var rightEyeOffsetY = 0.0
    // Positive curvature raises the center of the eyelid.
    var eyeArch = 0.0
    // A one-shot gesture can temporarily take over the caller's gaze target.
    var eyeGazeWeight = 1.0
    var eyeGestureGazeX = 0.0
    var eyeGestureGazeY = 0.0
    var loadingProgress = 0.0
    var yaw = 0.0
    /// Rotation in degrees about the horizontal axis. Positive values tip the top toward the viewer.
    var pitch = 0.0
    var accessoryRotation = 0.0
    var accessoryScaleY = 1.0
    var glowScale = 1.0
    var glowOpacity = 0.0
    var sheenProgress = 0.0

    func interpolated(to target: Self, progress: Double) -> Self {
        let fraction = progress.isFinite ? min(max(progress, 0), 1) : 0
        if fraction == 0 { return self }
        if fraction == 1 { return target }

        func mix(_ start: Double, _ end: Double) -> Double {
            start + (end - start) * fraction
        }

        return Self(
            offsetX: mix(offsetX, target.offsetX),
            offsetY: mix(offsetY, target.offsetY),
            scaleX: mix(scaleX, target.scaleX),
            scaleY: mix(scaleY, target.scaleY),
            rotation: mix(rotation, target.rotation),
            gazeX: mix(gazeX, target.gazeX),
            gazeY: mix(gazeY, target.gazeY),
            eyeOpen: mix(eyeOpen, target.eyeOpen),
            eyeWidth: mix(eyeWidth, target.eyeWidth),
            eyeTilt: mix(eyeTilt, target.eyeTilt),
            leftEyeOpen: mix(leftEyeOpen, target.leftEyeOpen),
            rightEyeOpen: mix(rightEyeOpen, target.rightEyeOpen),
            leftEyeTilt: mix(leftEyeTilt, target.leftEyeTilt),
            rightEyeTilt: mix(rightEyeTilt, target.rightEyeTilt),
            leftEyeOffsetY: mix(leftEyeOffsetY, target.leftEyeOffsetY),
            rightEyeOffsetY: mix(rightEyeOffsetY, target.rightEyeOffsetY),
            eyeArch: mix(eyeArch, target.eyeArch),
            eyeGazeWeight: mix(eyeGazeWeight, target.eyeGazeWeight),
            eyeGestureGazeX: mix(eyeGestureGazeX, target.eyeGestureGazeX),
            eyeGestureGazeY: mix(eyeGestureGazeY, target.eyeGestureGazeY),
            loadingProgress: mix(loadingProgress, target.loadingProgress),
            yaw: mix(yaw, target.yaw),
            pitch: mix(pitch, target.pitch),
            accessoryRotation: mix(accessoryRotation, target.accessoryRotation),
            accessoryScaleY: mix(accessoryScaleY, target.accessoryScaleY),
            glowScale: mix(glowScale, target.glowScale),
            glowOpacity: mix(glowOpacity, target.glowOpacity),
            sheenProgress: mix(sheenProgress, target.sheenProgress)
        )
    }
}

/// Keeps the automatic blink phase continuous when its rate changes.
struct BotBlinkClock {
    private(set) var speed: Double
    private var anchorTime: TimeInterval = 0
    private var anchorElapsed: TimeInterval = 0

    init(speed: Double) {
        self.speed = BotMotion.normalizedBlinkSpeed(speed)
    }

    mutating func setSpeed(_ speed: Double, at time: TimeInterval) {
        let nextSpeed = BotMotion.normalizedBlinkSpeed(speed)
        guard nextSpeed != self.speed else { return }

        let time = time.isFinite ? max(anchorTime, time) : anchorTime
        anchorElapsed = elapsed(at: time)
        anchorTime = time
        self.speed = nextSpeed
    }

    func elapsed(at time: TimeInterval) -> TimeInterval {
        guard time.isFinite else { return anchorElapsed }
        let delta = max(0, time - anchorTime)
        return min(anchorElapsed + delta * speed, .greatestFiniteMagnitude)
    }
}

enum BotMotion {
    static func normalizedBlinkSpeed(_ speed: Double) -> Double {
        speed.isFinite ? min(max(speed, 0), 2) : 1
    }

    static func pose(
        for state: BotState,
        elapsed: TimeInterval,
        phase: Double,
        intensity: Double,
        reduceMotion: Bool,
        expression: BotExpression = .automatic,
        idleMotion: Double = 0.5,
        blinkSpeed: Double = 1,
        blinkElapsed: TimeInterval? = nil,
        traits: BuddyTraits = BuddyTraits(seed: ""),
        stateElapsed: TimeInterval? = nil
    ) -> BotPose {
        var pose = basePose(for: state, side: traits.side)
        guard state != .loading else { return pose }
        pose.rotation += traits.tilt
        if reduceMotion { return applying(expression, to: pose) }

        let level = idleMotion.isFinite ? min(max(idleMotion, 0), 1) : 0.5
        let idleMotionScale = state == .idle || state == .resting ? level + 2 * level * level : 1
        let speech = intensity.isFinite ? min(max(intensity, 0), 1) : 0
        let strength = state == .speaking ? speech : idleMotionScale

        // Breathing, blinks and idle glances keep their own clocks across state changes.
        // Reactions such as the "done" jump start when the state changes.
        let time = elapsed.isFinite ? max(0, elapsed) : 0
        let age = stateElapsed.flatMap { $0.isFinite ? max(0, $0) : nil } ?? time
        let stagger = phase.isFinite ? phase.truncatingRemainder(dividingBy: 2 * .pi) : 0
        let shift = traits.phase * 10
        let ambient = time + shift
        switch state {
        case .working, .thinking, .error, .offline, .surprised:
            break // These states give the accessory its own movement.
        default:
            pose.accessoryRotation = sway(at: ambient, period: 5.2) * strength
        }

        switch state {
        case .idle:
            let glance = cycle(ambient, traits.glance, phase: stagger)
            let left = pulse(glance, 0.38, 0.42, 0.58, holdUntil: 0.54)
            let right = pulse(glance, 0.80, 0.84, 0.96, holdUntil: 0.92)
            pose.gazeX = (-0.035 * left + 0.030 * right) * strength / 0.12
            pose.gazeY = (0.004 * left - 0.012 * right) * strength / 0.10

        case .listening:
            if age < 0.52 {
                let lift = pulse(age / 0.52, 0, 0.40, 1, curve: out)
                pose.offsetY -= 0.020 * lift
                pose.scaleX *= 1 - 0.020 * lift
                pose.scaleY *= 1 + 0.035 * lift
            } else {
                animate(nod, at: cycle(age - 0.52, 3.2), pose: &pose)
            }

        case .thinking:
            let progress = cycle(age, 3.4)
            pose.rotation += oscillation(progress, first: 0.25, second: 0.75) * 2.6
            pose.gazeX -= oscillation(progress, first: 0.35, second: 0.85) * 0.014 / 0.12
            pose.sheenProgress = sheen(at: age, period: 2.6)
            pose.accessoryRotation = age < 0.25 ? 0 : sway(at: age - 0.25, period: 3.4)

        case .working:
            let progress = cycle(age, 1.5)
            animate(hop, at: progress, pose: &pose)
            animate(accessoryHop, at: progress, pose: &pose)
            let scan = pulse(cycle(age, 3), 0, 0.45, 1, holdUntil: 0.55)
            pose.gazeX = (0.08 * scan - 0.04) / 0.12
            pose.sheenProgress = sheen(at: age, period: 1.5)

        case .waiting:
            if age < 0.68 {
                animate(perk, at: age / 0.68, pose: &pose)
            } else {
                animate(hey, at: cycle(age - 0.68, 2.4), pose: &pose)
            }
            let glow = pulse(cycle(age, 2.4), 0, 0.5, 1)
            pose.glowOpacity = 0.75 + 0.25 * glow
            pose.glowScale = 0.92 + 0.14 * glow

        case .speaking:
            if age < 0.38 {
                let inhale = pulse(age / 0.38, 0, 0.6, 1, curve: out) * speech
                pose.scaleX *= 1 - 0.025 * inhale
                pose.scaleY *= 1 + 0.045 * inhale
            } else {
                animate(talk, at: cycle(age - 0.38, 1.7), pose: &pose, strength: speech)
            }
            let ripple = cycle(age, 1.7)
            let chatter = 0.012 * pulse(ripple, 0, 0.27, 0.44) + 0.014 * pulse(ripple, 0.44, 0.74, 1)
            pose.gazeY -= speech * chatter / 0.10
            pose.glowOpacity = speech * pulse(ripple, 0, 0.25, 1, curve: out)
            pose.glowScale = 1 + speech * (0.36 * out.value(at: ripple) - 0.18)

        case .done:
            if age < 1.2 {
                animate(joy, at: age / 1.2, pose: &pose)
            } else {
                pose.rotation += 2 * oscillation(cycle(age - 1.2, 3.6), first: 0.3, second: 0.7)
            }

        case .error:
            if age < 0.52 { animate(shiver, at: age / 0.52, pose: &pose) }

        case .offline:
            if age < 1.4 { animate(doze, at: age / 1.4, pose: &pose) }
            let sleep = pulse(cycle(ambient, 6.5, phase: stagger), 0, 0.45, 1)
            pose.scaleX *= 1 + 0.012 * sleep
            pose.scaleY *= 1 + 0.040 * sleep

        case .reading:
            let breath = wave(at: ambient, frequency: 1 / traits.breath, phase: stagger)
            let scan = readingScan(at: time, phase: stagger)
            pose.gazeX = scan.x
            pose.gazeY = scan.y
            // The head follows the eyes a little and nods down at each new line.
            pose.offsetX += 0.012 * scan.x
            pose.offsetY += 0.006 * breath + 0.010 * scan.lineReturn
            pose.rotation += 2.4 * scan.x - 1.5 * scan.lineReturn
            pose.eyeOpen -= 0.05 * scan.lineReturn

        case .happy:
            let bounce = pow((1 + wave(at: time, frequency: 1.48, phase: stagger)) / 2, 2)
            pose.offsetY -= 0.105 * bounce
            pose.scaleX -= 0.09 * bounce
            pose.scaleY += 0.14 * bounce
            pose.rotation += 8.0 * wave(at: time, frequency: 0.74, phase: stagger)
            pose.eyeOpen += 0.16 * bounce

        case .sad:
            let slowBreath = wave(at: time, frequency: 0.30, phase: stagger)
            let sigh = sighCurve(at: time, phase: stagger)
            pose.offsetY += 0.008 * slowBreath - 0.020 * sigh.inhale + 0.022 * sigh.exhale
            pose.scaleX += 0.010 * slowBreath - 0.015 * sigh.inhale + 0.020 * sigh.exhale
            pose.scaleY -= 0.012 * slowBreath - 0.030 * sigh.inhale + 0.030 * sigh.exhale
            pose.rotation += 2.5 * wave(at: time, frequency: 0.16, phase: stagger) + 2 * sigh.exhale
            pose.gazeX += 0.10 * wave(at: time, frequency: 0.11, phase: stagger + 1)
            pose.gazeY += 0.10 * sigh.exhale - 0.08 * sigh.inhale
            pose.eyeOpen *= 1 - 0.35 * sigh.exhale

        case .surprised:
            let startle = startleCurve(at: age)
            pose.accessoryRotation = -8 * startle.jolt + 12 * startle.wobble
            pose.offsetY -= 0.055 * startle.jolt
            pose.scaleX -= 0.040 * startle.jolt + 0.030 * startle.wobble
            pose.scaleY += 0.070 * startle.jolt + 0.045 * startle.wobble
            pose.rotation += -3.5 * startle.jolt + 3 * startle.wobble
            pose.eyeOpen += 0.22 * startle.jolt
            pose.eyeWidth += 0.10 * startle.jolt

        case .resting:
            let breath = wave(at: ambient, frequency: 1 / traits.breath, phase: stagger)
            pose.offsetY += 0.009 * breath * idleMotionScale
            pose.scaleX += 0.016 * breath * idleMotionScale
            pose.scaleY -= 0.015 * breath * idleMotionScale
            pose.rotation += 1.5 * wave(at: time, frequency: 0.26, phase: stagger) * idleMotionScale

        case .loading:
            return pose
        }

        switch state {
        case .idle, .listening, .thinking, .working, .waiting, .speaking, .done, .error:
            let period = traits.breath * (state == .error ? 1.4 : 1)
            let inhale = pulse(cycle(ambient, period, phase: stagger), 0, 0.5, 1) * strength
            pose.scaleX *= 1 - 0.006 * inhale
            pose.scaleY *= 1 + 0.020 * inhale
        default:
            break
        }

        pose = applying(expression, to: pose)
        let blinkRate = normalizedBlinkSpeed(blinkSpeed)
        let skipBlink = expression == .automatic
            && (state == .resting || state == .done || state == .offline || state == .error)
        if blinkRate > 0 && expression != .sleepy && !skipBlink {
            let blinkTime = blinkElapsed ?? time * blinkRate
            let normalizedTime = blinkTime.isFinite ? max(0, blinkTime) : 0
            let progress = cycle(normalizedTime + 0.7 * shift, traits.blink, phase: stagger)
            let closure = traits.doubleBlink
                ? pulse(progress, 0.84, 0.865, 0.89) + pulse(progress, 0.93, 0.955, 0.98)
                : pulse(progress, 0.90, 0.93, 0.96)
            pose.eyeOpen *= 1 - 0.92 * closure
        }
        return pose
    }

    static func apply(_ animation: BotEyeAnimation, to pose: BotPose, elapsed: TimeInterval) -> BotPose {
        applyingEyeGesture(eyeGesture(for: animation, elapsed: elapsed), to: pose)
    }

    /// Samples an eye gesture as a change relative to the live pose.
    static func eyeGesture(
        for animation: BotEyeAnimation?,
        elapsed: TimeInterval,
        from source: BotPose = .init()
    ) -> BotPose {
        let carryDuration = 0.14
        guard elapsed.isFinite, elapsed > 0 else { return source }
        guard elapsed < (animation?.duration ?? carryDuration) else { return BotPose() }
        let progress = smoothStep(elapsed / carryDuration)
        var result = BotPose()
        guard let animation else { return source.interpolated(to: result, progress: progress) }

        switch animation {
        case .blink, .doubleBlink:
            let first = lidClosure(at: elapsed, closing: 0.067, hold: 0.025, opening: 0.133)
            let second = animation == .doubleBlink
                ? lidClosure(at: elapsed - 0.255, closing: 0.058, hold: 0.022, opening: 0.140)
                : 0
            result.eyeOpen *= 1 - 0.92 * max(first, second)

        case .winkLeft, .winkRight:
            let closure = lidClosure(at: elapsed, closing: 0.10, hold: 0.12, opening: 0.20)
            if animation == .winkLeft {
                result.leftEyeOpen *= 1 - 0.89 * closure
                result.leftEyeTilt += 12 * closure
                result.leftEyeOffsetY -= 0.012 * closure
            } else {
                result.rightEyeOpen *= 1 - 0.89 * closure
                result.rightEyeTilt -= 12 * closure
                result.rightEyeOffsetY -= 0.012 * closure
            }

        case .lookAround:
            let progress = elapsed / animation.duration
            let influence = smoothStep(progress / 0.17) * smoothStep((1 - progress) / 0.20)
            let horizontal = -0.91 * tanh(2.4 * sin(2 * .pi * progress))
            let vertical = -0.31 * sin(.pi * progress)
            result.gazeX = horizontal * influence
            result.gazeY = vertical * influence
            result.eyeGazeWeight = 1 - influence
            result.eyeOpen *= 1 + 0.12 * influence

        case .eyeRoll:
            let progress = elapsed / animation.duration
            let influence = smoothStep(progress / 0.22) * smoothStep((1 - progress) / 0.26)
            let angle = .pi * (1 + smoothStep(progress))
            result.gazeX = 0.75 * cos(angle) * influence
            result.gazeY = 0.96 * sin(angle) * influence
            result.eyeGazeWeight = 1 - influence
            result.eyeOpen *= 1 - 0.22 * influence
        }

        return source == BotPose() ? result : source.interpolated(to: result, progress: progress)
    }

    static func applyingEyeGesture(_ gesture: BotPose, to pose: BotPose) -> BotPose {
        var result = pose
        result.eyeOpen *= gesture.eyeOpen
        result.leftEyeOpen *= gesture.leftEyeOpen
        result.rightEyeOpen *= gesture.rightEyeOpen
        result.leftEyeTilt += gesture.leftEyeTilt
        result.rightEyeTilt += gesture.rightEyeTilt
        result.leftEyeOffsetY += gesture.leftEyeOffsetY
        result.rightEyeOffsetY += gesture.rightEyeOffsetY
        result.gazeX = pose.gazeX * gesture.eyeGazeWeight + gesture.gazeX
        result.gazeY = pose.gazeY * gesture.eyeGazeWeight + gesture.gazeY
        result.eyeGestureGazeX = pose.eyeGestureGazeX * gesture.eyeGazeWeight + gesture.gazeX
        result.eyeGestureGazeY = pose.eyeGestureGazeY * gesture.eyeGazeWeight + gesture.gazeY
        result.eyeGazeWeight *= gesture.eyeGazeWeight
        return result
    }

    private static func applying(_ expression: BotExpression, to pose: BotPose) -> BotPose {
        guard expression != .automatic else { return pose }
        var pose = pose
        pose.gazeX *= 0.25
        pose.gazeY *= 0.25
        pose.eyeOpen = 1
        pose.eyeWidth = 1
        pose.eyeTilt = 0
        pose.eyeArch = 0

        switch expression {
        case .automatic, .neutral:
            break
        case .joyful:
            pose.gazeY -= 0.13
            pose.eyeOpen = 0.50
            pose.eyeWidth = 1.43
            pose.eyeArch = 0.94
        case .surprised:
            pose.gazeY -= 0.15
            pose.eyeOpen = 1.45
            pose.eyeWidth = 1.19
        case .skeptical:
            pose.gazeX += 0.23
            pose.eyeWidth = 1.12
            pose.leftEyeOpen = 0.53
            pose.rightEyeOpen = 1.17
            pose.leftEyeTilt = -10
            pose.rightEyeTilt = 17
            pose.leftEyeOffsetY = 0.020
            pose.rightEyeOffsetY = -0.034
        case .focused:
            pose.gazeY -= 0.14
            pose.eyeOpen = 0.40
            pose.eyeWidth = 1.28
            pose.eyeTilt = -21
        case .sleepy:
            pose.gazeY += 0.12
            pose.eyeOpen = 0.23
            pose.eyeWidth = 1.22
            pose.eyeArch = -0.69
        case .sad:
            pose.gazeY += 0.42
            pose.eyeOpen = 0.43
            pose.eyeWidth = 1.23
            pose.eyeTilt = 24
            pose.eyeArch = -0.27
        }

        return pose
    }

    private static func basePose(for state: BotState, side: Double) -> BotPose {
        switch state {
        case .idle:
            BotPose()
        case .listening:
            BotPose(scaleX: 1.025, scaleY: 0.975, rotation: side * 3, gazeY: 0.50, eyeOpen: 1.08, eyeWidth: 1.08)
        case .thinking:
            BotPose(scaleY: 1.01, gazeX: side * 0.035 / 0.12, gazeY: -0.55, eyeOpen: 0.78)
        case .working:
            BotPose(scaleX: 1.02, scaleY: 0.98, gazeY: 0.30, eyeOpen: 0.8)
        case .waiting:
            BotPose(scaleX: 0.975, scaleY: 1.045, gazeY: -0.15, eyeOpen: 1.14, eyeWidth: 1.14, glowOpacity: 1)
        case .speaking:
            BotPose(gazeY: -0.20, eyeOpen: 0.92, glowOpacity: 1)
        case .done:
            BotPose(gazeY: -0.10, eyeArch: 1)
        case .error:
            BotPose(
                scaleX: 1.04, scaleY: 0.93, rotation: side * -4, gazeY: 0.35,
                eyeOpen: 0.36, eyeWidth: 1.15, eyeTilt: 14, accessoryRotation: side * 26
            )
        case .offline:
            BotPose(scaleX: 1.035, scaleY: 0.955, gazeY: 0.30, eyeArch: -1, accessoryRotation: side * 32)
        case .reading:
            BotPose(
                offsetY: 0.012,
                scaleX: 1.01,
                scaleY: 0.985,
                rotation: -3,
                gazeX: -0.78,
                gazeY: 0.12,
                eyeOpen: 0.80,
                eyeWidth: 1.06
            )
        case .happy:
            BotPose(
                offsetY: 0.012,
                scaleX: 1.055,
                scaleY: 0.97,
                rotation: -3,
                gazeY: -0.22,
                eyeOpen: 0.59,
                eyeWidth: 1.28,
                eyeArch: 1
            )
        case .sad:
            BotPose(
                offsetY: 0.035,
                scaleX: 1.05,
                scaleY: 0.93,
                rotation: 6,
                gazeX: -0.08,
                gazeY: 0.40,
                eyeOpen: 0.50,
                eyeWidth: 1.18,
                eyeTilt: 22
            )
        case .surprised:
            BotPose(
                offsetY: -0.040,
                scaleX: 0.93,
                scaleY: 1.10,
                rotation: -4,
                gazeY: -0.12,
                eyeOpen: 1.40,
                eyeWidth: 1.16
            )
        case .resting:
            BotPose(
                offsetY: 0.045,
                scaleX: 1.04,
                scaleY: 0.91,
                rotation: 10,
                gazeY: 0.14,
                eyeOpen: 0.16,
                eyeWidth: 1.12,
                eyeArch: -1
            )
        case .loading:
            BotPose(loadingProgress: 1)
        }
    }

    /// A slow breath in, then a longer breath out that lets the body sink, every few seconds.
    private static func sighCurve(at time: TimeInterval, phase: Double) -> (inhale: Double, exhale: Double) {
        let period = 4.6
        let shifted = time + phase / (2 * .pi) * period
        let local = shifted - (shifted / period).rounded(.down) * period
        let inhale = local < 1.0 ? sin(.pi * local / 1.0) : 0
        let exhale = local >= 0.8 && local < 2.2 ? sin(.pi * (local - 0.8) / 1.4) : 0
        return (inhale, exhale)
    }

    /// A sharp jolt after entrance, followed by a damped wobble.
    private static func startleCurve(at time: TimeInterval) -> (jolt: Double, wobble: Double) {
        guard time.isFinite, time > 0, time < 1.0 else { return (0, 0) }
        let rise = 0.14
        let settle = 1 - smoothStep((time - 0.62) / 0.38)
        let jolt = time < rise ? smoothStep(time / rise) : exp(-(time - rise) * 4.5)
        let wobble = exp(-time * 3.2) * sin(2 * .pi * 3.5 * time)
        return (jolt * settle, wobble * settle)
    }

    /// Fixations step from left to right along a line, then the eyes sweep back and drop to the next line.
    private static func readingScan(at time: TimeInterval, phase: Double) -> (x: Double, y: Double, lineReturn: Double) {
        let lineDuration = 2.3
        let linesPerPage = 4.0
        let sweepShare = 0.82
        let fixations = 4.0
        let width = 0.78
        let firstLine = 0.12
        let lineSpacing = 0.14

        let shifted = time + phase / (2 * .pi) * lineDuration
        let line = (shifted / lineDuration).rounded(.down)
        let progress = shifted / lineDuration - line
        let index = line.truncatingRemainder(dividingBy: linesPerPage)
        let lineY = firstLine + lineSpacing * index
        let nextLineY = index + 1 < linesPerPage ? lineY + lineSpacing : firstLine

        guard progress >= sweepShare else {
            let position = progress / sweepShare * fixations
            let fixation = min(position.rounded(.down), fixations - 1)
            let saccade = smoothStep((position - fixation - 0.78) / 0.22)
            let along = (fixation + saccade) / fixations
            return (-width + 2 * width * along, lineY, 0)
        }

        let back = smoothStep((progress - sweepShare) / (1 - sweepShare))
        return (width - 2 * width * back, lineY + (nextLineY - lineY) * back, sin(.pi * back))
    }

    private static func wave(at time: TimeInterval, frequency: Double, phase: Double) -> Double {
        sin((time.truncatingRemainder(dividingBy: 1 / frequency) * frequency) * 2 * .pi + phase)
    }

    private static func smoothStep(_ progress: Double) -> Double {
        let fraction = min(max(progress, 0), 1)
        return fraction * fraction * (3 - 2 * fraction)
    }

    private static func lidClosure(
        at time: TimeInterval,
        closing: TimeInterval,
        hold: TimeInterval,
        opening: TimeInterval
    ) -> Double {
        smoothStep(time / closing) * smoothStep((closing + hold + opening - time) / opening)
    }
}

// Timing and keyframes adapted from getumbrel/murmur, src/ui/buddy.css (MIT).
private extension BotMotion {
    static let out = UnitCurve.bezier(startControlPoint: .init(x: 0.16, y: 1), endControlPoint: .init(x: 0.3, y: 1))
    static let sheet = UnitCurve.bezier(startControlPoint: .init(x: 0.32, y: 0.72), endControlPoint: .init(x: 0, y: 1))
    static let spring = UnitCurve.bezier(startControlPoint: .init(x: 0.2, y: 0.8), endControlPoint: .init(x: 0.4, y: 1))

    static func cycle(_ time: Double, _ period: Double, phase: Double = 0) -> Double {
        let turns = time.truncatingRemainder(dividingBy: period) / period + phase / (2 * .pi)
        return turns - turns.rounded(.down)
    }

    /// Rise, optionally hold, and fall, easing each segment independently.
    static func pulse(
        _ progress: Double, _ start: Double, _ peak: Double, _ end: Double,
        holdUntil: Double? = nil, curve: UnitCurve = .easeInOut
    ) -> Double {
        guard progress > start && progress < end else { return 0 }
        if progress < peak { return curve.value(at: (progress - start) / (peak - start)) }
        let fall = holdUntil ?? peak
        if progress <= fall { return 1 }
        return 1 - curve.value(at: (progress - fall) / (end - fall))
    }

    /// From the rest pose to -1, across to +1, then back to rest.
    static func oscillation(_ progress: Double, first: Double, second: Double) -> Double {
        if progress < first { return -UnitCurve.easeInOut.value(at: progress / first) }
        if progress < second { return 2 * UnitCurve.easeInOut.value(at: (progress - first) / (second - first)) - 1 }
        return 1 - UnitCurve.easeInOut.value(at: (progress - second) / (1 - second))
    }

    static func sway(at time: Double, period: Double) -> Double {
        -3 + 7 * pulse(cycle(time, period), 0, 0.5, 1)
    }

    static func sheen(at time: Double, period: Double) -> Double {
        sheet.value(at: min(1, cycle(time, period) / 0.7))
    }

    /// The easing on a keyframe applies to the segment that follows it.
    typealias Frame = (time: Double, pose: BotPose, curve: UnitCurve)

    static func animate(_ frames: [Frame], at progress: Double, pose: inout BotPose, strength: Double = 1) {
        guard let next = frames.firstIndex(where: { $0.time > progress }), next > 0 else { return }
        let a = frames[next - 1]
        let b = frames[next]
        let fraction = a.curve.value(at: (progress - a.time) / (b.time - a.time))
        let delta = a.pose.interpolated(to: b.pose, progress: fraction)
        pose.offsetX += delta.offsetX * strength
        pose.offsetY += delta.offsetY * strength
        pose.scaleX *= 1 + (delta.scaleX - 1) * strength
        pose.scaleY *= 1 + (delta.scaleY - 1) * strength
        pose.rotation += delta.rotation * strength
        pose.accessoryRotation += delta.accessoryRotation * strength
        pose.accessoryScaleY *= 1 + (delta.accessoryScaleY - 1) * strength
    }

    static let nod: [Frame] = [
        (0.58, .init(), .easeInOut),
        (0.66, .init(offsetY: 0.012, scaleX: 1.02, scaleY: 0.965), .easeInOut),
        (0.76, .init(offsetY: -0.006, scaleX: 0.99, scaleY: 1.015), .easeInOut),
        (0.86, .init(), .easeInOut)
    ]

    static let hop: [Frame] = [
        (0, .init(), .easeOut),
        (0.07, .init(scaleX: 1.07, scaleY: 0.90), .easeOut),
        (0.17, .init(offsetY: -0.065, scaleX: 0.95, scaleY: 1.07), .easeOut),
        (0.25, .init(offsetY: -0.085, scaleY: 1.01), .easeIn),
        (0.34, .init(scaleX: 1.08, scaleY: 0.90), .easeOut),
        (0.41, .init(scaleX: 0.98, scaleY: 1.03), .easeInOut),
        (0.46, .init(scaleX: 1.05, scaleY: 0.94), .easeOut),
        (0.54, .init(offsetY: -0.040, scaleX: 0.97, scaleY: 1.04), .easeIn),
        (0.62, .init(scaleX: 1.06, scaleY: 0.92), .easeOut),
        (0.70, .init(scaleX: 0.99, scaleY: 1.015), .easeInOut),
        (0.78, .init(), .linear)
    ]

    static let accessoryHop: [Frame] = [
        (0.10, .init(), .linear),
        (0.20, .init(accessoryRotation: -14, accessoryScaleY: 0.92), .linear),
        (0.31, .init(accessoryRotation: 10, accessoryScaleY: 1.06), .linear),
        (0.40, .init(accessoryRotation: -12, accessoryScaleY: 0.94), .linear),
        (0.50, .init(accessoryRotation: 7), .linear),
        (0.58, .init(accessoryRotation: -9), .linear),
        (0.67, .init(accessoryRotation: 8), .linear),
        (0.78, .init(accessoryRotation: -4), .linear),
        (0.90, .init(), .linear)
    ]

    static let perk: [Frame] = [
        (0, .init(), .easeInOut),
        (0.22, .init(scaleX: 1.06, scaleY: 0.90), spring),
        (0.48, .init(offsetY: -0.070, scaleX: 0.94, scaleY: 1.09), .easeIn),
        (0.68, .init(scaleX: 1.04, scaleY: 0.95), .easeOut),
        (0.84, .init(scaleX: 0.99, scaleY: 1.015), .linear),
        (1, .init(), .linear)
    ]

    static let hey: [Frame] = [
        (0.52, .init(), out),
        (0.58, .init(scaleX: 1.05, scaleY: 0.93), out),
        (0.65, .init(offsetY: -0.070, scaleX: 0.96, scaleY: 1.05, rotation: -3), out),
        (0.72, .init(scaleX: 1.04, scaleY: 0.95), out),
        (0.78, .init(offsetY: -0.040, scaleX: 0.98, scaleY: 1.03, rotation: 3), out),
        (0.85, .init(scaleX: 1.02, scaleY: 0.98), out),
        (0.92, .init(), out)
    ]

    static let talk: [Frame] = [
        (0, .init(), .easeInOut),
        (0.09, .init(scaleX: 0.975, scaleY: 1.045), .easeInOut),
        (0.17, .init(scaleX: 1.015, scaleY: 0.98), .easeInOut),
        (0.27, .init(scaleX: 0.97, scaleY: 1.055), .easeInOut),
        (0.36, .init(scaleX: 1.02, scaleY: 0.975), .easeInOut),
        (0.44, .init(), .easeInOut),
        (0.55, .init(scaleX: 0.985, scaleY: 1.03), .easeInOut),
        (0.62, .init(scaleX: 1.01, scaleY: 0.99), .easeInOut),
        (0.74, .init(scaleX: 0.965, scaleY: 1.06), .easeInOut),
        (0.85, .init(scaleX: 1.015, scaleY: 0.98), .easeInOut),
        (1, .init(), .easeInOut)
    ]

    static let joy: [Frame] = [
        (0, .init(), .easeInOut),
        (0.18, .init(offsetY: 0.010, scaleX: 1.10, scaleY: 0.84), spring),
        (0.34, .init(offsetY: -0.15, scaleX: 0.92, scaleY: 1.10, rotation: -5), .easeOut),
        (0.46, .init(offsetY: -0.18, scaleX: 1.01, rotation: 4), .easeIn),
        (0.58, .init(scaleX: 1.10, scaleY: 0.87), .easeOut),
        (0.70, .init(scaleX: 0.96, scaleY: 1.05), .easeInOut),
        (0.82, .init(scaleX: 1.02, scaleY: 0.98), .easeInOut),
        (0.92, .init(), .linear)
    ]

    static let shiver: [Frame] = [
        (0, .init(), .easeInOut),
        (0.12, .init(offsetX: -0.022, scaleX: 1.03, scaleY: 0.97), .easeInOut),
        (0.26, .init(offsetX: 0.020), .easeInOut),
        (0.40, .init(offsetX: -0.016), .easeInOut),
        (0.54, .init(offsetX: 0.012), .easeInOut),
        (0.68, .init(offsetX: -0.007), .easeInOut),
        (0.82, .init(offsetX: 0.003), .easeInOut),
        (1, .init(), .easeInOut)
    ]

    static let doze: [Frame] = [
        (0, .init(), .easeInOut),
        (0.32, .init(scaleX: 0.96, scaleY: 1.06), .easeInOut),
        (0.70, .init(scaleX: 1.015, scaleY: 0.985), .easeInOut),
        (1, .init(), .easeInOut)
    ]
}
