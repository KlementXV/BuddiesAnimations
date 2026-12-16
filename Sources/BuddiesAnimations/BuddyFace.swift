import SwiftUI

/// The face shares the body's 100-unit coordinate space. Both eyes follow one
/// target so that looking into a corner never changes the gap between them.
struct BuddyFace {
    let centerY: Double
    let gap: Double
    let width: Double
    let height: Double

    init(traits: BuddyTraits, size: CGFloat) {
        centerY = traits.top + traits.h * traits.eyeY
        gap = traits.w * traits.eyeGap
        let natural = traits.w * 0.102 * traits.eyeScale
        let unit = 100 / max(16, size)
        width = max(natural, (size < 24 ? 2.2 : 1.6) * unit)
        height = max(natural * 1.85, (size < 24 ? 4.2 : 3) * unit)
    }

    func center(for gaze: BotGaze, pose: BotPose, in outline: Path) -> CGPoint {
        let rest = CGPoint(x: 50, y: centerY)
        guard gaze != .center else { return rest }

        // Only the upper arch can meet the eyes. Check the outermost upper
        // corner of the pair, allowing for tilted or raised eyes and blinks.
        let halfWidth = gap / 2 + width * pose.eyeWidth * (pose.eyeArch == 0 ? 0.55 : 0.8)
        let halfHeight = height * max(1, pose.eyeOpen * max(pose.leftEyeOpen, pose.rightEyeOpen)) / 2
        let rise = 100 * min(0, pose.leftEyeOffsetY, pose.rightEyeOffsetY)
        func point(_ amount: Double) -> CGPoint {
            CGPoint(x: 50 + gaze.x * 12 * amount, y: centerY + gaze.y * 10 * amount)
        }
        func fits(_ amount: Double) -> Bool {
            let center = point(amount)
            return outline.contains(CGPoint(x: 50 + abs(center.x - 50) + halfWidth, y: center.y - halfHeight + rise))
        }
        if fits(1) { return point(1) }

        var low = 0.0, high = 1.0
        for _ in 0..<10 {
            let mid = (low + high) / 2
            if fits(mid) { low = mid } else { high = mid }
        }
        return point(low)
    }
}

extension BuddyDrawing {
    func drawFace(in context: GraphicsContext, pose: BotPose, gaze: BotGazeAim, turn: BotTurn, tip: BotTurn) {
        let center = face.center(for: gaze.direction(in: pose), pose: pose, in: outline)
        for side in [-1.0, 1.0] {
            let left = side < 0
            let rise = left ? pose.leftEyeOffsetY : pose.rightEyeOffsetY
            let horizontal = turn.eye(at: (center.x + side * face.gap / 2 - 50) / 100)
            let vertical = tip.eye(at: (center.y - 50) / 100 + rise)
            guard horizontal.opacity > 0, vertical.opacity > 0 else { continue }

            var eye = context
            eye.opacity *= horizontal.opacity * vertical.opacity
            eye.translateBy(x: 50 + horizontal.offsetX * 100, y: 50 + vertical.offsetX * 100)
            eye.scaleBy(x: horizontal.widthScale, y: vertical.widthScale)
            eye.rotate(by: .degrees(side * pose.eyeTilt + (left ? pose.leftEyeTilt : pose.rightEyeTilt)))
            let openness = pose.eyeOpen * (left ? pose.leftEyeOpen : pose.rightEyeOpen)
            drawEye(in: eye, width: face.width * pose.eyeWidth, openness: openness, arch: pose.eyeArch)
        }
    }

    private func drawEye(in context: GraphicsContext, width: Double, openness: Double, arch: Double) {
        let amount = min(1, abs(arch))
        let color = palette.eye
        if amount < 1, openness > 0 {
            var eye = context
            eye.opacity *= 1 - amount
            let height = face.height * openness
            let rect = CGRect(x: -width / 2, y: -height / 2, width: width, height: height)
            let pill = Path(roundedRect: rect, cornerRadius: min(width, height) / 2)
            if size < 40 || openness < 0.35 {
                eye.fill(pill, with: .color(color.color))
            } else {
                eye.fill(pill.offsetBy(dx: 0, dy: 0.6), with: .color(.white.opacity(0.28)))
                eye.fill(pill, with: .radialGradient(
                    Gradient(stops: [
                        .init(color: Oklch(color.l + 0.08, color.c, color.h).color, location: 0),
                        .init(color: color.color, location: 0.55),
                        .init(color: Oklch(color.l - 0.06, color.c, color.h).color, location: 1)
                    ]),
                    center: CGPoint(x: -0.1 * width, y: -0.2 * height), startRadius: 0, endRadius: 0.9 * height
                ))
                eye.clip(to: pill)
                eye.translateBy(x: -0.07 * width, y: -0.24 * height)
                eye.rotate(by: .degrees(-12))
                let glint = CGRect(x: -0.17 * width, y: -0.13 * height, width: 0.34 * width, height: 0.26 * height)
                eye.fill(Path(ellipseIn: glint), with: .color(.white.opacity(0.92)))
            }
        }

        if amount > 0 {
            // Murmur replaces each pill with the top quarter of a ring on
            // completion, and turns the arc over when the Buddy is asleep.
            var lid = context
            if arch < 0 { lid.scaleBy(x: 1, y: -1) }
            let radius = width * 1.05
            let stroke = min(radius, max(2.6, 120 / size))
            let center = CGPoint(x: 0, y: radius - face.height * (arch < 0 ? 0.01 : 0.44))
            let arc = Path { path in
                path.addArc(center: center, radius: radius - stroke / 2,
                            startAngle: .degrees(-135), endAngle: .degrees(-45), clockwise: false)
            }
            lid.stroke(arc, with: .color(color.opacity(amount)), lineWidth: stroke)
        }
    }
}
