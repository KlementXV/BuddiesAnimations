import Foundation

struct BotLoadingDot: Equatable {
    let offsetX: Double
    let offsetY: Double
    let scale: Double
    let opacity: Double

    fileprivate func interpolated(to target: Self, progress: Double) -> Self {
        Self(
            offsetX: mix(offsetX, target.offsetX, progress),
            offsetY: mix(offsetY, target.offsetY, progress),
            scale: mix(scale, target.scale, progress),
            opacity: mix(opacity, target.opacity, progress)
        )
    }
}

struct BotLoadingFrame: Equatable {
    let mascotScale: Double
    let mascotOpacity: Double
    let eyesOpacity: Double
    /// The dots, from left to right. The center dot replaces the mascot.
    let dots: [BotLoadingDot]
    var bodyOffsetY = 0.0
    var bodyStretch = 1.0
    var bodyYaw = 0.0
    var eyeOpenness = 1.0

    func interpolated(to target: Self, progress: Double) -> Self {
        guard progress.isFinite, progress > 0 else { return self }
        guard progress < 1 else { return target }

        return Self(
            mascotScale: mix(mascotScale, target.mascotScale, progress),
            mascotOpacity: mix(mascotOpacity, target.mascotOpacity, progress),
            eyesOpacity: mix(eyesOpacity, target.eyesOpacity, progress),
            dots: zip(dots, target.dots).map { dot, destination in
                dot.interpolated(to: destination, progress: progress)
            },
            bodyOffsetY: mix(bodyOffsetY, target.bodyOffsetY, progress),
            bodyStretch: mix(bodyStretch, target.bodyStretch, progress),
            bodyYaw: mix(bodyYaw, target.bodyYaw, progress),
            eyeOpenness: mix(eyeOpenness, target.eyeOpenness, progress)
        )
    }
}

struct BotEyeProjection: Equatable {
    let offsetX: Double
    let widthScale: Double
    let opacity: Double
}

/// Projection of a turn around the body's vertical axis. Positive angles turn to the viewer's right.
struct BotTurn: Equatable {
    static let front = Self(degrees: 0)

    private let facing: Double
    private let side: Double

    init(degrees: Double) {
        let angle = degrees.isFinite ? degrees.remainder(dividingBy: 360) : 0
        let radians = angle * .pi / 180
        facing = cos(radians)
        side = sin(radians)
    }

    var widthScale: Double { hypot(facing, 0.52 * side) }
    var backShade: Double { 0.15 * ramp(-facing, from: 0, to: 1) }

    /// X coordinates are relative to the original body width, as with the loading dots.
    func eye(at offset: Double) -> BotEyeProjection {
        guard offset.isFinite else { return BotEyeProjection(offsetX: 0, widthScale: 0.15, opacity: 0) }

        let surfaceOffset = min(max(offset / 0.39, -1), 1)
        let eyeFacing = facing - surfaceOffset * side
        return BotEyeProjection(
            offsetX: offset * facing + 0.19 * side,
            widthScale: min(max(eyeFacing, 0.15), 1),
            opacity: ramp(eyeFacing, from: 0, to: 0.28)
        )
    }
}

enum BotLoadingMotion {
    static let dotDiameter = 0.125
    static let transitionDuration: TimeInterval = 0.56
    static let returnDuration: TimeInterval = 0.68

    private static let dotSpacing = 0.215
    private static let outerDotStartScale = 0.55
    private static let waveDuration = 1.18
    static let mascotFrame = BotLoadingFrame(
        mascotScale: 1,
        mascotOpacity: 1,
        eyesOpacity: 1,
        dots: [
            BotLoadingDot(offsetX: 0, offsetY: 0, scale: outerDotStartScale, opacity: 0),
            BotLoadingDot(offsetX: 0, offsetY: 0, scale: 1, opacity: 0),
            BotLoadingDot(offsetX: 0, offsetY: 0, scale: outerDotStartScale, opacity: 0)
        ]
    )

    /// Vertical lift in body diameters. A reversal carries the current offset into the normal pose blend.
    static func hopOffset(transitionProgress: Double, contraction: Double) -> Double {
        guard transitionProgress.isFinite, contraction.isFinite, contraction > 0 else { return 0 }

        let takeoff = ramp(transitionProgress, from: 0.03, to: 0.42)
        let landing = ramp(transitionProgress, from: 0.42, to: 0.94)
        return -0.14 * min(contraction, 1) * takeoff * (1 - landing)
    }

    /// Horizontal turn in degrees, completed while the mascot is still in the air.
    static func yawAngle(transitionProgress: Double, contraction: Double) -> Double {
        guard transitionProgress.isFinite, contraction.isFinite, contraction > 0 else { return 0 }

        return 360 * min(contraction, 1) * ramp(transitionProgress, from: 0.06, to: 0.70)
    }

    /// Geometry is relative to the normal body diameter. `elapsed` keeps the wave continuous on reversal.
    static func frame(
        progress: Double,
        elapsed: TimeInterval,
        reduceMotion: Bool,
        mascotOffsetY: Double = 0
    ) -> BotLoadingFrame {
        let progress = progress.isFinite ? min(max(progress, 0), 1) : 0
        guard progress > 0 else { return mascotFrame }

        let shrink = ramp(progress, from: 0, to: 0.80)
        let centerDot = ramp(progress, from: 0.69, to: 0.91)
        let outerSpread = ramp(progress, from: 0.76, to: 1)
        let outerDots = ramp(progress, from: 0.81, to: 1)
        let wave = reduceMotion ? 0 : ramp(progress, from: 0.77, to: 1)
        let time = elapsed.isFinite ? max(0, elapsed).truncatingRemainder(dividingBy: waveDuration) : 0
        let centerOffset = !reduceMotion && mascotOffsetY.isFinite ? mascotOffsetY : 0

        return BotLoadingFrame(
            mascotScale: 1 - (1 - dotDiameter * 1.16) * shrink,
            mascotOpacity: 1 - centerDot,
            eyesOpacity: 1 - ramp(progress, from: 0.50, to: 0.74),
            dots: (0..<3).map { index in
                let isCenter = index == 1
                let reveal = isCenter ? centerDot : outerDots
                let lift = wave > 0 ? pulse(at: time, index: index) : 0
                let scale = isCenter ? 1 : outerDotStartScale + (1 - outerDotStartScale) * outerDots
                return BotLoadingDot(
                    offsetX: Double(index - 1) * dotSpacing * outerSpread,
                    offsetY: (isCenter ? centerOffset : 0) - 0.040 * lift * wave,
                    scale: scale * (1 + 0.13 * lift * wave),
                    opacity: reveal * (1 - 0.28 * (1 - lift) * wave)
                )
            }
        )
    }

    /// Gather the sampled dots before growing and waking the mascot.
    static func reassembly(progress: Double, from source: BotLoadingFrame) -> BotLoadingFrame {
        guard progress.isFinite, progress > 0 else { return source }
        guard progress < 1, source != mascotFrame else { return mascotFrame }

        let activity = max(1 - source.mascotScale, 1 - source.mascotOpacity)
        let gather = ramp(progress, from: 0.02, to: 0.29)
        let outerFade = ramp(progress, from: 0.16, to: 0.30)
        let takeOver = ramp(progress, from: 0.25 * activity, to: 0.43)
        let centerFade = ramp(progress, from: 0.31, to: 0.43)
        let grow = ramp(progress, from: 0.30 * activity, to: 0.76)
        let relax = ramp(progress, from: 0, to: 0.40)
        let rise = ramp(progress, from: 0.38, to: 0.56) * (1 - ramp(progress, from: 0.56, to: 0.73))
        let settle = ramp(progress, from: 0.70, to: 0.80) * (1 - ramp(progress, from: 0.80, to: 0.98))
        let turn = ramp(progress, from: 0.30, to: 0.60) * (1 - ramp(progress, from: 0.60, to: 0.96))
        let eyeReveal = ramp(progress, from: 0.50 * (1 - source.eyesOpacity), to: 0.72)
        let open = ramp(progress, from: 0.52 * (1 - source.eyesOpacity), to: 0.77)
        let startingOpenness = min(source.eyeOpenness, mix(0.14, 1, source.eyesOpacity))
        let gatheringOpacity = (source.dots[0].opacity + source.dots[2].opacity) * 0.20

        return BotLoadingFrame(
            mascotScale: mix(source.mascotScale, 1, grow) + 0.026 * activity * settle,
            mascotOpacity: mix(source.mascotOpacity, 1, takeOver),
            eyesOpacity: mix(source.eyesOpacity, 1, eyeReveal),
            dots: source.dots.enumerated().map { index, dot in
                let center = index == 1
                let scale = mix(dot.scale, mascotFrame.dots[index].scale, gather)
                let opacity = center
                    ? mix(dot.opacity, min(1, dot.opacity + gatheringOpacity), gather) * (1 - centerFade)
                    : dot.opacity * (1 - outerFade)
                return BotLoadingDot(
                    offsetX: dot.offsetX * (1 - gather),
                    offsetY: dot.offsetY * (1 - gather),
                    scale: scale,
                    opacity: opacity
                )
            },
            bodyOffsetY: mix(source.bodyOffsetY, 0, relax) - 0.017 * activity * rise,
            bodyStretch: mix(source.bodyStretch, 1, relax) + activity * (0.020 * settle - 0.027 * rise),
            bodyYaw: mix(source.bodyYaw, 0, relax) + 24 * activity * turn,
            eyeOpenness: mix(mix(source.eyeOpenness, startingOpenness, relax), 1, open)
        )
    }

    private static func pulse(at time: TimeInterval, index: Int) -> Double {
        let stagger = 0.16 * Double(index)
        let duration = 0.40
        let position = (time + waveDuration - stagger).truncatingRemainder(dividingBy: waveDuration)
        guard position < duration else { return 0 }
        let rise = sin(.pi * position / duration)
        return rise * rise
    }
}

private func mix(_ start: Double, _ end: Double, _ progress: Double) -> Double {
    start + (end - start) * progress
}

private func ramp(_ progress: Double, from start: Double, to end: Double) -> Double {
    let fraction = min(max((progress - start) / (end - start), 0), 1)
    return fraction * fraction * (3 - 2 * fraction)
}
