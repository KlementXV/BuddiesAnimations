import SwiftUI

struct BuddyCanvas: View {
    let style: BotStyle
    let state: BotState
    let pose: BotPose
    let gaze: BotGazeAim
    let loading: BotLoadingFrame?
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            if side > 0, side.isFinite {
                let drawing = BuddyDrawing(style: style, state: state, size: side)
                Canvas { context, size in
                    context.translateBy(x: (size.width - side) / 2, y: (size.height - side) / 2)
                    context.scaleBy(x: side / 100, y: side / 100)
                    drawing.draw(in: context, pose: pose, gaze: gaze, loading: loading, dark: colorScheme == .dark)
                } symbols: {
                    BuddyBody(drawing: drawing).tag(0)
                }
            }
        }
    }
}

/// All geometry uses Murmur's 100 × 100 view box. Only the small-size
/// simplifications and minimum line weights depend on the display size.
struct BuddyDrawing {
    let traits: BuddyTraits
    let state: BotState
    let size: CGFloat
    let outline: Path
    let face: BuddyFace
    let palette: BuddyPalette
    var tiny: Bool { size < 24 }

    init(style: BotStyle, state: BotState, size: CGFloat) {
        traits = style.traits
        self.state = state
        self.size = size
        outline = traits.body(tiny: size < 24)
        face = BuddyFace(traits: traits, size: size)
        palette = BuddyPalette(hue: style.hue, state: state)
    }

    func draw(in context: GraphicsContext, pose: BotPose, gaze: BotGazeAim, loading: BotLoadingFrame?, dark: Bool) {
        if let loading { drawDots(loading.dots, in: context) }
        let opacity = loading?.mascotOpacity ?? 1
        guard opacity > 0 else { return }
        var scene = context
        scene.opacity *= opacity * (state == .offline ? 0.85 : 1)
        let scale = loading?.mascotScale ?? 1
        var floor = scene
        floor.opacity *= scale
        drawGlow(in: floor, pose: pose)
        drawShadow(in: floor, pose: pose, dark: dark)

        let turn = BotTurn(degrees: pose.yaw + (loading?.bodyYaw ?? 0))
        let tip = BotTurn(degrees: pose.pitch)
        let pitch = pose.pitch * .pi / 180
        let tipScale = (cos(pitch) < 0 ? -1.0 : 1.0) * hypot(cos(pitch), 0.25 * sin(pitch))
        let profile = CGAffineTransform(translationX: 50, y: 50)
            .scaledBy(x: turn.widthScale, y: tipScale)
            .translatedBy(x: -50, y: -50)
        let accessory = CGAffineTransform(translationX: 50 + traits.accX, y: traits.top + 3)
            .rotated(by: pose.accessoryRotation * .pi / 180)
            .scaledBy(x: 1, y: pose.accessoryScaleY)
            .translatedBy(x: -10, y: -20)

        // Stances pivot at the feet. Flips and the transition to dots turn
        // around the centre so the face and accessory stay on the same body.
        let stretch = loading?.bodyStretch ?? 1
        let transform = CGAffineTransform(
            translationX: 50 + pose.offsetX * 100,
            y: 50 + (pose.offsetY + (loading?.bodyOffsetY ?? 0)) * 100
        )
        .scaledBy(x: scale * stretch, y: scale / stretch)
        .translatedBy(x: 0, y: BuddyTraits.floor - 50)
        .rotated(by: pose.rotation * .pi / 180)
        .scaledBy(x: pose.scaleX, y: pose.scaleY)
        .translatedBy(x: -50, y: -BuddyTraits.floor)

        let projected = profile.concatenating(transform)
        var bounds = outline.applying(projected).cgPath.boundingBoxOfPath
        let decorated = !tiny && traits.acc != .none
        if decorated {
            let box = CGRect(x: 3, y: 4, width: 15, height: 16)
            bounds = bounds.union(box.applying(accessory.concatenating(projected)))
        }
        let extent = max(50, 50 - bounds.minX, 50 - bounds.minY, bounds.maxX - 50, bounds.maxY - 50)
        if extent > 50 {
            scene.translateBy(x: 50, y: 50)
            scene.scaleBy(x: 50 / extent, y: 50 / extent)
            scene.translateBy(x: -50, y: -50)
        }
        scene.concatenate(transform)
        var body = scene
        body.concatenate(profile)
        if decorated {
            var head = body
            head.concatenate(accessory)
            drawAccessory(in: head)
        }
        if let symbol = body.resolveSymbol(id: 0) {
            body.draw(symbol, in: CGRect(x: 0, y: 0, width: 100, height: 100))
        }
        let shade = max(turn.backShade, tip.backShade)
        if shade > 0 { body.fill(outline, with: .color(.black.opacity(shade))) }
        drawSheen(in: body, progress: pose.sheenProgress)

        let eyesOpacity = loading?.eyesOpacity ?? 1
        guard eyesOpacity > 0 else { return }
        body.opacity *= eyesOpacity * max(0, 1 - shade / 0.15)
        drawCheeks(in: body)
        scene.clip(to: outline.applying(profile))
        scene.opacity *= eyesOpacity
        var expression = pose
        expression.eyeOpen *= loading?.eyeOpenness ?? 1
        drawFace(in: scene, pose: expression, gaze: gaze, turn: turn, tip: tip)
    }

    private func drawDots(_ dots: [BotLoadingDot], in context: GraphicsContext) {
        for dot in dots where dot.opacity > 0 {
            var dotContext = context
            dotContext.opacity *= dot.opacity
            let radius = 50 * BotLoadingMotion.dotDiameter * dot.scale
            dotContext.translateBy(x: 50 + dot.offsetX * 100, y: 50 + dot.offsetY * 100)
            let rect = CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2)
            dotContext.fill(Path(ellipseIn: rect), with: .radialGradient(
                palette.gradient, center: CGPoint(x: -radius * 0.3, y: -radius * 0.7),
                startRadius: 0, endRadius: 2 * radius
            ))
        }
    }
}
