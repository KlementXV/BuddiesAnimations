import Foundation

/// A short body gesture that plays over the mascot's current state.
public enum BotBodyAnimation: String, CaseIterable, Sendable {
    /// Jump in place while facing forward.
    case jump
    /// Jump in place and make one rightward turn around the vertical axis.
    case spinningJump
    /// Crouch, leap high, and flip forward head over heels before landing.
    case salto
    /// Leap high and make two rightward turns around the vertical axis.
    case doubleSpin
    /// Dip forward and lift back up in agreement.
    case nod
    /// Turn briefly from side to side.
    case shakeHead
    /// Lean to one side with two small waves.
    case greet
    /// Make two quick hops with smiling eyes.
    case celebrate

    /// Playback length in seconds.
    public var duration: TimeInterval {
        switch self {
        case .jump, .spinningJump: BotBodyMotion.duration
        case .salto: BotBodyMotion.salto.duration
        case .doubleSpin: BotBodyMotion.doubleSpin.duration
        case .nod: 0.48
        case .shakeHead: 0.62
        case .greet: 0.90
        case .celebrate: 1.04
        }
    }
}

/// A request to play a body gesture once. Use a new action to replay it.
public struct BotBodyAction: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let animation: BotBodyAnimation

    public init(_ animation: BotBodyAnimation, id: UUID = UUID()) {
        self.id = id
        self.animation = animation
    }
}

struct BotBodyPose: Equatable {
    /// Vertical position in body diameters, with negative values above the resting position.
    var offsetY = 0.0
    /// The change in width. Height uses the reciprocal scale to preserve volume.
    var squash = 0.0
    /// Rotation in degrees about the vertical axis. Positive values turn to the viewer's right.
    var yaw = 0.0
    /// Rotation in degrees about the horizontal axis. Positive values tip the top toward the viewer.
    var pitch = 0.0
    var offsetX = 0.0
    var rotation = 0.0
    var accessoryRotation = 0.0
    var smile = 0.0

    func applying(to base: BotPose) -> BotPose {
        var pose = base
        let stretch = 1 + squash
        pose.offsetX += offsetX
        pose.offsetY += offsetY
        pose.scaleX *= stretch
        pose.scaleY /= stretch
        pose.rotation += rotation
        pose.yaw += yaw
        pose.pitch += pitch
        pose.eyeOpen *= 1 - 0.44 * smile
        pose.eyeWidth *= 1 + 0.20 * smile
        pose.eyeArch += (0.95 - pose.eyeArch) * smile
        pose.accessoryRotation += accessoryRotation - 50 * max(0, -offsetY)
        return pose
    }
}

enum BotBodyMotion {
    static let duration: TimeInterval = 0.72

    private static let carryDuration: TimeInterval = 0.15
    private static let takeoff: TimeInterval = 0.105
    private static let touchdown: TimeInterval = 0.545

    static func pose(
        for animation: BotBodyAnimation?,
        elapsed: TimeInterval,
        from source: BotBodyPose = .init()
    ) -> BotBodyPose {
        guard elapsed.isFinite, elapsed > 0 else { return source }
        guard elapsed < (animation?.duration ?? carryDuration) else { return BotBodyPose() }

        let carry = 1 - ease(elapsed, from: 0, to: carryDuration)
        var pose = BotBodyPose(
            offsetY: source.offsetY * carry,
            squash: source.squash * carry,
            yaw: source.yaw * carry,
            pitch: source.pitch * carry,
            offsetX: source.offsetX * carry,
            rotation: source.rotation * carry,
            accessoryRotation: source.accessoryRotation * carry,
            smile: source.smile * carry
        )
        guard let animation else { return pose }

        switch animation {
        case .jump, .spinningJump:
            animateJump(elapsed, spinning: animation == .spinningJump, pose: &pose)
        case .salto:
            animateAerial(elapsed, salto, pose: &pose)
        case .doubleSpin:
            animateAerial(elapsed, doubleSpin, pose: &pose)
        case .nod:
            let dip = pulse(elapsed, from: 0, peak: 0.15, to: 0.32)
            let lift = pulse(elapsed, from: 0.18, peak: 0.31, to: animation.duration)
            pose.offsetY += 0.065 * dip - 0.023 * lift
            pose.squash += 0.11 * dip - 0.03 * lift
            pose.rotation += 9 * dip - 3 * lift
        case .shakeHead:
            let progress = elapsed / animation.duration
            let shake = sin(4 * .pi * progress) * sin(.pi * progress)
            pose.offsetX += 0.057 * shake
            pose.yaw += 36 * shake
            pose.rotation += 7 * shake
        case .greet:
            let progress = elapsed / animation.duration
            let lean = pulse(elapsed, from: 0, peak: 0.32, to: animation.duration)
            let wave = sin(4 * .pi * progress) * sin(.pi * progress)
            pose.offsetX += 0.042 * lean
            pose.rotation += 13 * lean + 5 * wave
            pose.accessoryRotation += 16 * wave - 8 * lean
            pose.smile = min(1, pose.smile + 0.54 * lean)
        case .celebrate:
            let first = pulse(elapsed, from: 0.07, peak: 0.25, to: 0.48)
            let second = pulse(elapsed, from: 0.48, peak: 0.66, to: 0.86)
            let land = pulse(elapsed, from: 0.40, peak: 0.47, to: 0.55)
                + pulse(elapsed, from: 0.78, peak: 0.86, to: 0.99)
            pose.offsetY += -0.14 * first - 0.10 * second + 0.024 * land
            pose.squash += 0.11 * land - 0.065 * (first + second)
            pose.rotation += 7 * (first - second)
            pose.accessoryRotation -= 11 * (first + second)
            let smile = ease(elapsed, from: 0, to: 0.15) * (1 - ease(elapsed, from: 0.71, to: animation.duration))
            pose.smile = min(1, pose.smile + smile)
        }
        return pose
    }

    private static func animateJump(_ elapsed: TimeInterval, spinning: Bool, pose: inout BotBodyPose) {
        let anticipation = pulse(elapsed, from: 0, peak: 0.064, to: takeoff)
        let launch = pulse(elapsed, from: 0.075, peak: 0.151, to: 0.24)
        let landing = pulse(elapsed, from: touchdown, peak: 0.59, to: 0.67)
        let settle = pulse(elapsed, from: 0.61, peak: 0.659, to: duration)
        let flight = min(max((elapsed - takeoff) / (touchdown - takeoff), 0), 1)
        let height = 4 * flight * (1 - flight)

        pose.offsetY += 0.028 * anticipation - 0.205 * height + 0.016 * landing - 0.006 * settle
        pose.squash += 0.095 * anticipation - 0.035 * launch + 0.11 * landing - 0.025 * settle
        if spinning {
            pose.yaw += 360 * ease(elapsed, from: takeoff + 0.007, to: touchdown - 0.013)
        }
    }

    /// The timing and shape of a high jump with turns in the air.
    struct Aerial {
        let duration: TimeInterval
        let takeoff: TimeInterval
        let touchdown: TimeInterval
        let height: Double
        /// Degrees around the vertical axis; positive turns to the viewer's right.
        let yaw: Double
        /// Degrees about the horizontal axis; positive flips forward, face first.
        let flip: Double
        /// How much the body curls up while turning.
        let tuck: Double
    }

    static let salto = Aerial(
        duration: 1.02, takeoff: 0.17, touchdown: 0.79, height: 0.30, yaw: 0, flip: 360, tuck: 0.10
    )
    static let doubleSpin = Aerial(
        duration: 0.94, takeoff: 0.13, touchdown: 0.71, height: 0.27, yaw: 720, flip: 0, tuck: 0
    )

    private static func animateAerial(_ elapsed: TimeInterval, _ jump: Aerial, pose: inout BotBodyPose) {
        let anticipation = pulse(elapsed, from: 0, peak: jump.takeoff * 0.62, to: jump.takeoff)
        let launch = pulse(elapsed, from: jump.takeoff * 0.7, peak: jump.takeoff + 0.07, to: jump.takeoff + 0.16)
        let landing = pulse(elapsed, from: jump.touchdown, peak: jump.touchdown + 0.05, to: jump.touchdown + 0.14)
        let settle = pulse(elapsed, from: jump.touchdown + 0.08, peak: jump.touchdown + 0.13, to: jump.duration)
        let flight = min(max((elapsed - jump.takeoff) / (jump.touchdown - jump.takeoff), 0), 1)
        let height = 4 * flight * (1 - flight)
        let turn = ease(elapsed, from: jump.takeoff + 0.02, to: jump.touchdown - 0.03)
        let curl = sin(.pi * turn)

        pose.offsetY += 0.040 * anticipation - jump.height * height + 0.022 * landing - 0.008 * settle
        pose.squash += 0.14 * anticipation - 0.05 * launch + jump.tuck * curl + 0.13 * landing - 0.03 * settle
        pose.yaw += jump.yaw * turn
        pose.pitch += jump.flip * turn
    }

    private static func pulse(_ time: TimeInterval, from start: TimeInterval, peak: TimeInterval, to end: TimeInterval) -> Double {
        ease(time, from: start, to: peak) * (1 - ease(time, from: peak, to: end))
    }

    private static func ease(_ time: TimeInterval, from start: TimeInterval, to end: TimeInterval) -> Double {
        let progress = min(max((time - start) / (end - start), 0), 1)
        return progress * progress * (3 - 2 * progress)
    }
}
