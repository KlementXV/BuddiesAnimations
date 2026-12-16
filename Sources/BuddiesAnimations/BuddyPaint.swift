// Colour and lighting adapted from Murmur's src/ui/buddy.css.
// Copyright (c) 2026 Umbrel, Inc. Distributed under the MIT license (see LICENSE).

import SwiftUI

struct BuddyPalette {
    let base: Oklch
    let eye: Oklch
    let warm: Bool

    init(hue: Double, state: BotState) {
        let offline = state == .offline
        base = Oklch(offline ? 0.74 : 0.66, offline ? 0.018 : state == .error ? 0.1 : 0.19, hue)
        eye = offline ? Oklch(0.36, 0.01, hue) : Oklch(0.25, 0.07, hue)
        warm = state == .waiting
    }

    var gradient: Gradient {
        let high = base.lab.mix(0.42, Oklch(0.97, 0.045, 60).lab)
        let low = Oklch(base.l - 0.13, base.c * 1.06, base.h).lab.mix(0.86, Oklch(0.42, 0.15, 285).lab)
        return Gradient(stops: [
            .init(color: high.color, location: 0),
            .init(color: base.color, location: 0.52),
            .init(color: low.color, location: 1)
        ])
    }

    var shade: Color {
        Oklch(base.l - 0.3, base.c * 0.95, base.h).lab.mix(0.85, Oklch(0.3, 0.12, 285).lab).color
    }

    var rim: Color { warm ? Oklch(0.9, 0.17, 80).color : Oklch(0.98, 0.03, base.h).color }

    var bounce: Color {
        warm ? Oklch(0.86, 0.15, 72).color : base.lab.mix(0.55, Oklch(0.93, 0.06, base.h).lab).color
    }
}

/// A separate Canvas symbol keeps the body's lighting independent of animated transforms.
struct BuddyBody: View {
    let drawing: BuddyDrawing

    var body: some View {
        let unit = drawing.size / 100
        let path = drawing.outline.applying(CGAffineTransform(scaleX: unit, y: unit))
        let palette = drawing.palette
        let t = drawing.traits
        let gradient = EllipticalGradient(
            gradient: palette.gradient,
            center: UnitPoint(x: 0.35, y: 0.12),
            startRadiusFraction: 0, endRadiusFraction: 1.02
        )

        ZStack(alignment: .topLeading) {
            path.fill(gradient
                .shadow(.inner(color: palette.shade.opacity(0.5), radius: 7.5 * unit, x: -5 * unit, y: -7 * unit))
                .shadow(.inner(color: palette.bounce.opacity(0.4), radius: 1.8 * unit, x: -0.4 * unit, y: -2.6 * unit))
                .shadow(.inner(color: palette.rim.opacity(0.38), radius: 1.8 * unit, x: 1.6 * unit, y: 2.6 * unit))
            )
            if !drawing.tiny {
                Ellipse()
                    .fill(EllipticalGradient(stops: [
                        .init(color: .white.opacity(0.42), location: 0),
                        .init(color: .white.opacity(0.14), location: 0.5),
                        .init(color: .white.opacity(0), location: 1)
                    ]))
                    .frame(width: t.w * 0.60 * unit, height: t.h * 0.34 * unit)
                    .rotationEffect(.degrees(-30))
                    .position(x: (50 - t.w * 0.16) * unit, y: (t.top + t.h * 0.19) * unit)
                    .clipShape(path)
            }
        }
        .frame(width: drawing.size, height: drawing.size, alignment: .topLeading)
    }
}

extension BuddyDrawing {
    func drawAccessory(in context: GraphicsContext) {
        let base = palette.base
        let (l, c, h) = (base.l, base.c, base.h)
        let stalk = GraphicsContext.Shading.color(Oklch(l - 0.1, c * 1.05, h + 8).color)
        typealias Parts = BuddyAccessoryPaths
        switch traits.acc {
        case .none:
            break
        case .sprout:
            context.stroke(Parts.stalk, with: stalk, style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            context.fill(Parts.leaf, with: .color(Oklch(l + 0.06, c * 1.05, h - 4).color))
            context.fill(Parts.leaf2, with: .color(Oklch(l + 0.12, c * 0.85, h - 8).color))
        case .tuft:
            context.fill(Parts.tuft, with: .color(Oklch(l + 0.1, c * 0.85, h - 8).color))
        case .antenna:
            context.stroke(Parts.antenna, with: stalk, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            context.fill(Parts.bulb, with: .color(Oklch(l + 0.08, c * 1.1, h - 6).color))
            if size >= 40 { context.fill(Parts.shine, with: .color(.white.opacity(0.75))) }
        }
    }

    func drawCheeks(in context: GraphicsContext) {
        guard !tiny, state != .offline, traits.rosy || state == .done else { return }
        let blush = Oklch(0.78, 0.14, 12)
        let alpha = state == .done ? 0.85 : 0.38
        for sign in [-1.0, 1.0] {
            var cheek = context
            cheek.translateBy(x: 50 + sign * (face.gap / 2 + face.width * 0.6),
                              y: face.centerY + face.height * 0.55 + 4)
            cheek.scaleBy(x: 7, y: 4)
            cheek.fillDisc(Gradient(colors: [blush.opacity(0.75 * alpha), blush.opacity(0)]))
        }
    }

    func drawSheen(in context: GraphicsContext, progress: Double) {
        guard !tiny, progress > 0, progress < 1, state == .thinking || state == .working else { return }
        let x = progress * 160 - 30
        var sheen = context
        if state == .working { sheen.opacity *= 0.7 }
        sheen.fill(outline, with: .linearGradient(
            Gradient(stops: [
                .init(color: .white.opacity(0), location: 0),
                .init(color: Oklch(0.98, 0.04, palette.base.h).opacity(0.32), location: 0.45),
                .init(color: .white.opacity(0.42), location: 0.52),
                .init(color: .white.opacity(0), location: 1)
            ]),
            startPoint: CGPoint(x: x - 23, y: 46), endPoint: CGPoint(x: x + 23, y: 54)
        ))
    }

    func drawGlow(in context: GraphicsContext, pose: BotPose) {
        guard pose.glowOpacity > 0, state == .waiting || state == .speaking else { return }
        var glow = context
        glow.opacity *= pose.glowOpacity
        glow.translateBy(x: 50, y: traits.top + traits.h * 0.52)
        glow.scaleBy(x: 64 * pose.glowScale, y: 64 * pose.glowScale)
        let ring = Oklch(0.75, 0.15, palette.base.h)
        glow.fillDisc(Gradient(stops: state == .waiting ? [
            .init(color: Oklch(0.84, 0.15, 75).opacity(0.55), location: 0),
            .init(color: Oklch(0.82, 0.15, 72).opacity(0.28), location: 0.45),
            .init(color: Oklch(0.8, 0.15, 70).opacity(0), location: 1)
        ] : [
            .init(color: ring.opacity(0), location: 0.62),
            .init(color: ring.opacity(0.38), location: 0.78),
            .init(color: ring.opacity(0), location: 1)
        ]))
    }

    func drawShadow(in context: GraphicsContext, pose: BotPose, dark: Bool) {
        let lift = max(0, -pose.offsetY)
        var shadow = context
        shadow.opacity *= (state == .offline ? 0.7 : 1) * max(0.18, 1 - lift * 4)
        shadow.translateBy(x: 50, y: BuddyTraits.floor)
        shadow.scaleBy(x: traits.w * 0.6 * (1 - lift), y: 4.5)
        let hue = Oklch(dark ? 0.62 : 0.40, dark ? 0.12 : 0.08, palette.base.h)
        shadow.fillDisc(Gradient(colors: [hue.opacity(dark ? 0.26 : 0.14), hue.opacity(0)]))
        shadow.scaleBy(x: 0.78, y: 0.62)
        let ink = dark ? Color.black : Color(red: 0.126, green: 0.162, blue: 0.234)
        shadow.fillDisc(Gradient(stops: [
            .init(color: ink.opacity(dark ? 0.7 : 0.34), location: 0),
            .init(color: ink.opacity(dark ? 0.25 : 0.12), location: 0.55),
            .init(color: ink.opacity(0), location: 1)
        ]))
    }
}

private extension GraphicsContext {
    func fillDisc(_ gradient: Gradient) {
        fill(Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2)),
             with: .radialGradient(gradient, center: .zero, startRadius: 0, endRadius: 1))
    }
}
