import SpriteKit
import UIKit

/// The pattern inside a marble. Every colour has its own, so the game does
/// not rely on colour alone; the cup shows the same pattern.
enum MarblePattern {
    case swirl, stripes, dots, star, ring

    static func standard(for color: MarbleColor) -> MarblePattern {
        switch color {
        case .red: return .swirl
        case .blue: return .stripes
        case .yellow: return .dots
        case .green: return .star
        case .purple: return .ring
        }
    }
}

/// Draws everything on the tray with Core Graphics: beech wood, glass
/// marbles, cups and holes. All of it is drawn in code; there are no images.
/// The light comes from the top left.
enum TrayArt {

    // MARK: - Tray

    /// Padding around the tray inside its texture, to make room for the shadow.
    static func trayPadding(tile: CGFloat) -> CGFloat {
        tile * 0.45
    }

    static func tray(floor: CGSize, rim: CGFloat, tile: CGFloat) -> SKTexture {
        let padding = trayPadding(tile: tile)
        let size = CGSize(width: floor.width + 2 * (rim + padding), height: floor.height + 2 * (rim + padding))
        return render(size) { cg in
            let outer = CGRect(origin: .zero, size: size).insetBy(dx: padding, dy: padding)
            let inner = outer.insetBy(dx: rim, dy: rim)
            let outerPath = UIBezierPath(roundedRect: outer, cornerRadius: rim * 1.1).cgPath
            let innerPath = UIBezierPath(roundedRect: inner, cornerRadius: rim * 0.35).cgPath

            // Soft shadow of the whole tray on the table.
            cg.saveGState()
            cg.setShadow(
                offset: CGSize(width: rim * 0.25, height: rim * 0.6),
                blur: padding * 0.55,
                color: Palette.ink.cgColor(alpha: 0.32)
            )
            cg.setFillColor(Palette.rim.cgColor())
            cg.addPath(outerPath)
            cg.fillPath()
            cg.restoreGState()

            // The rim, lit from the top left.
            cg.saveGState()
            cg.addPath(outerPath)
            cg.clip()
            cg.drawLinearGradient(
                gradient([
                    (Palette.rim.shaded(0.16).cgColor(), 0),
                    (Palette.rim.cgColor(), 0.5),
                    (Palette.rim.shaded(-0.14).cgColor(), 1)
                ]),
                start: outer.origin,
                end: CGPoint(x: outer.maxX, y: outer.maxY),
                options: []
            )
            drawGrain(cg, in: outer, seed: 11, lines: Int(outer.height / 5))
            cg.restoreGState()

            // The floor of the tray.
            cg.saveGState()
            cg.addPath(innerPath)
            cg.clip()
            cg.setFillColor(Palette.tray.cgColor())
            cg.fill(inner)
            drawGrain(cg, in: inner, seed: 29, lines: Int(inner.height / 3))

            // The rim throws a shadow onto the floor.
            cg.setShadow(
                offset: CGSize(width: rim * 0.3, height: rim * 0.4),
                blur: rim * 0.6,
                color: Palette.ink.cgColor(alpha: 0.45)
            )
            cg.setFillColor(Palette.rim.cgColor())
            cg.addRect(inner.insetBy(dx: -rim * 3, dy: -rim * 3))
            cg.addPath(innerPath)
            cg.fillPath(using: .evenOdd)
            cg.restoreGState()
        }
    }

    /// Fine lines along the grain of the wood. Always the same for one seed.
    private static func drawGrain(_ cg: CGContext, in rect: CGRect, seed: UInt64, lines: Int) {
        var random = SplitMix64(seed: seed)
        cg.setLineCap(.round)
        for _ in 0..<max(lines, 0) {
            let y = rect.minY + CGFloat(random.next(below: 1000)) / 1000 * rect.height
            let wave = CGFloat(random.next(below: 100)) / 100 * 3 - 1.5
            let dark = random.next(below: 3) != 0
            let alpha = 0.03 + CGFloat(random.next(below: 100)) / 100 * 0.07
            cg.setStrokeColor((dark ? Palette.ink : PaletteColor(hex: 0xFFFFFF)).cgColor(alpha: alpha))
            cg.setLineWidth(0.5 + CGFloat(random.next(below: 100)) / 100)
            cg.move(to: CGPoint(x: rect.minX, y: y))
            cg.addCurve(
                to: CGPoint(x: rect.maxX, y: y + wave),
                control1: CGPoint(x: rect.minX + rect.width * 0.3, y: y + wave * 2),
                control2: CGPoint(x: rect.minX + rect.width * 0.7, y: y - wave * 2)
            )
            cg.strokePath()
        }
    }

    /// A linear shade, clear on the left and dark on the right. Laid over the
    /// floor while the tray is tilted.
    static func tiltShade() -> SKTexture {
        let size = CGSize(width: 64, height: 8)
        return render(size) { cg in
            cg.drawLinearGradient(
                gradient([
                    (PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0.10), 0),
                    (Palette.ink.cgColor(alpha: 0), 0.45),
                    (Palette.ink.cgColor(alpha: 0.22), 1)
                ]),
                start: .zero,
                end: CGPoint(x: size.width, y: 0),
                options: []
            )
        }
    }

    // MARK: - Fixtures

    /// A wooden block. The texture is 1.3 times the tile, to hold its shadow.
    static func wall(tile: CGFloat) -> SKTexture {
        let side = tile * 1.3
        return render(CGSize(width: side, height: side)) { cg in
            let block = CGRect(x: 0, y: 0, width: side, height: side).insetBy(dx: tile * 0.19, dy: tile * 0.19)
            let path = UIBezierPath(roundedRect: block, cornerRadius: tile * 0.13).cgPath

            cg.saveGState()
            cg.setShadow(
                offset: CGSize(width: tile * 0.05, height: tile * 0.08),
                blur: tile * 0.1,
                color: Palette.ink.cgColor(alpha: 0.45)
            )
            cg.setFillColor(Palette.rim.cgColor())
            cg.addPath(path)
            cg.fillPath()
            cg.restoreGState()

            cg.saveGState()
            cg.addPath(path)
            cg.clip()
            cg.drawLinearGradient(
                gradient([
                    (Palette.rim.shaded(0.2).cgColor(), 0),
                    (Palette.rim.shaded(-0.12).cgColor(), 1)
                ]),
                start: block.origin,
                end: CGPoint(x: block.maxX, y: block.maxY),
                options: []
            )
            drawGrain(cg, in: block, seed: 53, lines: Int(block.height / 4))
            cg.restoreGState()

            // A bright edge along the top.
            cg.setStrokeColor(PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0.25))
            cg.setLineWidth(max(tile * 0.03, 1))
            cg.addPath(UIBezierPath(roundedRect: block.insetBy(dx: tile * 0.03, dy: tile * 0.03), cornerRadius: tile * 0.1).cgPath)
            cg.strokePath()
        }
    }

    /// A hole: almost black, with a bevelled edge.
    static func hole(tile: CGFloat) -> SKTexture {
        let side = tile
        return render(CGSize(width: side, height: side)) { cg in
            let center = CGPoint(x: side / 2, y: side / 2)
            let outer = circle(center, tile * 0.44)
            let inner = circle(center, tile * 0.37)

            // The bevel is dark where it faces away from the light.
            cg.saveGState()
            cg.addEllipse(in: outer)
            cg.clip()
            cg.drawLinearGradient(
                gradient([
                    (Palette.tray.shaded(-0.42).cgColor(), 0),
                    (Palette.tray.shaded(-0.12).cgColor(), 0.6),
                    (Palette.tray.shaded(0.22).cgColor(), 1)
                ]),
                start: outer.origin,
                end: CGPoint(x: outer.maxX, y: outer.maxY),
                options: []
            )
            cg.restoreGState()

            cg.saveGState()
            cg.addEllipse(in: inner)
            cg.clip()
            cg.drawRadialGradient(
                gradient([
                    (PaletteColor(hex: 0x000000).cgColor(), 0),
                    (Palette.hole.cgColor(), 0.7),
                    (Palette.hole.shaded(0.12).cgColor(), 1)
                ]),
                startCenter: CGPoint(x: center.x - tile * 0.05, y: center.y - tile * 0.06),
                startRadius: 0,
                endCenter: center,
                endRadius: tile * 0.37,
                options: []
            )
            cg.restoreGState()
        }
    }

    /// A cup: a ring in the colour of its marble, with the same pattern inside.
    static func cup(color: MarbleColor, pattern: MarblePattern, tile: CGFloat) -> SKTexture {
        let side = tile
        let tint = Palette.marble(color)
        return render(CGSize(width: side, height: side)) { cg in
            let center = CGPoint(x: side / 2, y: side / 2)
            let recess = circle(center, tile * 0.42)

            // The hollow in the wood.
            cg.saveGState()
            cg.addEllipse(in: recess)
            cg.clip()
            cg.drawRadialGradient(
                gradient([
                    (Palette.rim.shaded(-0.5).cgColor(), 0),
                    (Palette.rim.shaded(-0.38).cgColor(), 0.75),
                    (Palette.rim.shaded(-0.6).cgColor(), 1)
                ]),
                startCenter: CGPoint(x: center.x + tile * 0.04, y: center.y + tile * 0.05),
                startRadius: 0,
                endCenter: center,
                endRadius: tile * 0.42,
                options: []
            )
            drawPattern(pattern, cg, center: center, radius: tile * 0.19, color: tint.shaded(0.15).cgColor(alpha: 0.95), grow: 0)
            cg.restoreGState()

            // The coloured ring.
            let ringWidth = tile * 0.105
            cg.setLineWidth(ringWidth)
            cg.setStrokeColor(tint.cgColor())
            cg.strokeEllipse(in: circle(center, tile * 0.39))

            // Light on the top-left of the ring, shade on the bottom-right.
            cg.setLineCap(.round)
            cg.setLineWidth(ringWidth * 0.3)
            cg.setStrokeColor(PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0.5))
            cg.addArc(center: center, radius: tile * 0.405, startAngle: .pi * 1.05, endAngle: .pi * 1.45, clockwise: false)
            cg.strokePath()
            cg.setStrokeColor(tint.shaded(-0.45).cgColor(alpha: 0.6))
            cg.addArc(center: center, radius: tile * 0.405, startAngle: .pi * 0.05, endAngle: .pi * 0.45, clockwise: false)
            cg.strokePath()
        }
    }

    // MARK: - Marbles

    static let marbleRadius: CGFloat = 0.38

    /// The coloured glass with its pattern. It is the same from every angle
    /// apart from the pattern, so it can spin while the marble rolls.
    static func marbleBody(color: MarbleColor, pattern: MarblePattern, tile: CGFloat) -> SKTexture {
        let radius = tile * marbleRadius
        let side = radius * 2
        let tint = Palette.marble(color)
        return render(CGSize(width: side, height: side)) { cg in
            let center = CGPoint(x: radius, y: radius)
            cg.addEllipse(in: circle(center, radius))
            cg.clip()
            cg.drawRadialGradient(
                gradient([
                    (tint.shaded(0.22).cgColor(), 0),
                    (tint.cgColor(), 0.55),
                    (tint.shaded(-0.28).cgColor(), 1)
                ]),
                startCenter: center,
                startRadius: 0,
                endCenter: center,
                endRadius: radius,
                options: []
            )
            // A dark outline under a white pattern keeps it readable on every colour.
            drawPattern(pattern, cg, center: center, radius: radius * 0.6, color: tint.shaded(-0.5).cgColor(alpha: 0.55), grow: 0.1)
            drawPattern(pattern, cg, center: center, radius: radius * 0.6, color: PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0.88), grow: 0)
        }
    }

    /// The shine of the glass: a bright spot at the top left and a darker
    /// edge. It lies on top of the body and does not spin.
    static func marbleGloss(tile: CGFloat) -> SKTexture {
        let radius = tile * marbleRadius
        let side = radius * 2
        return render(CGSize(width: side, height: side)) { cg in
            let center = CGPoint(x: radius, y: radius)
            cg.addEllipse(in: circle(center, radius))
            cg.clip()

            // Darker towards the edge, most of all at the bottom right.
            cg.drawRadialGradient(
                gradient([
                    (PaletteColor(hex: 0x000000).cgColor(alpha: 0), 0),
                    (PaletteColor(hex: 0x000000).cgColor(alpha: 0), 0.6),
                    (PaletteColor(hex: 0x000000).cgColor(alpha: 0.3), 1)
                ]),
                startCenter: CGPoint(x: radius * 0.8, y: radius * 0.78),
                startRadius: 0,
                endCenter: center,
                endRadius: radius * 1.05,
                options: [.drawsAfterEndLocation]
            )

            // The bright spot.
            cg.saveGState()
            cg.translateBy(x: radius * 0.62, y: radius * 0.52)
            cg.rotate(by: -.pi / 5)
            cg.scaleBy(x: 1, y: 0.62)
            cg.drawRadialGradient(
                gradient([
                    (PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0.95), 0),
                    (PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0.55), 0.45),
                    (PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0), 1)
                ]),
                startCenter: .zero,
                startRadius: 0,
                endCenter: .zero,
                endRadius: radius * 0.42,
                options: []
            )
            cg.restoreGState()

            // A faint glow where light leaves the glass, bottom right.
            cg.setLineCap(.round)
            cg.setLineWidth(radius * 0.09)
            cg.setStrokeColor(PaletteColor(hex: 0xFFFFFF).cgColor(alpha: 0.28))
            cg.addArc(center: center, radius: radius * 0.78, startAngle: .pi * 0.12, endAngle: .pi * 0.38, clockwise: false)
            cg.strokePath()
        }
    }

    /// The soft shadow under a marble.
    static func marbleShadow(tile: CGFloat) -> SKTexture {
        let radius = tile * marbleRadius * 1.15
        return render(CGSize(width: radius * 2, height: radius * 2)) { cg in
            let center = CGPoint(x: radius, y: radius)
            cg.drawRadialGradient(
                gradient([
                    (Palette.ink.cgColor(alpha: 0.42), 0),
                    (Palette.ink.cgColor(alpha: 0.34), 0.6),
                    (Palette.ink.cgColor(alpha: 0), 1)
                ]),
                startCenter: center,
                startRadius: 0,
                endCenter: center,
                endRadius: radius,
                options: []
            )
        }
    }

    // MARK: - Patterns

    /// Draws a pattern around `center`. `grow` thickens it by a fraction of
    /// the radius; that is used for the outline underneath.
    private static func drawPattern(
        _ pattern: MarblePattern,
        _ cg: CGContext,
        center: CGPoint,
        radius: CGFloat,
        color: CGColor,
        grow: CGFloat
    ) {
        cg.saveGState()
        cg.setFillColor(color)
        cg.setStrokeColor(color)
        cg.setLineCap(.round)
        cg.setLineJoin(.round)
        let extra = radius * grow

        switch pattern {
        case .swirl:
            cg.setLineWidth(radius * 0.26 + extra * 2)
            let steps = 48
            for step in 0...steps {
                let t = CGFloat(step) / CGFloat(steps)
                let angle = t * 2.1 * 2 * .pi
                let distance = radius * (0.08 + 0.92 * t)
                let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
                if step == 0 {
                    cg.move(to: point)
                } else {
                    cg.addLine(to: point)
                }
            }
            cg.strokePath()

        case .stripes:
            cg.setLineWidth(radius * 0.28 + extra * 2)
            let angle = -CGFloat.pi / 5
            let along = CGPoint(x: cos(angle), y: sin(angle))
            let across = CGPoint(x: -sin(angle), y: cos(angle))
            for index in -1...1 {
                let offset = CGFloat(index) * radius * 0.62
                let half = (radius * radius - offset * offset).squareRoot() * 0.92
                let middle = CGPoint(x: center.x + across.x * offset, y: center.y + across.y * offset)
                cg.move(to: CGPoint(x: middle.x - along.x * half, y: middle.y - along.y * half))
                cg.addLine(to: CGPoint(x: middle.x + along.x * half, y: middle.y + along.y * half))
                cg.strokePath()
            }

        case .dots:
            cg.fillEllipse(in: circle(center, radius * 0.24 + extra))
            for index in 0..<4 {
                let angle = .pi / 4 + CGFloat(index) * .pi / 2
                let dot = CGPoint(x: center.x + cos(angle) * radius * 0.7, y: center.y + sin(angle) * radius * 0.7)
                cg.fillEllipse(in: circle(dot, radius * 0.22 + extra))
            }

        case .star:
            let outer = radius * 1.02 + extra
            let inner = radius * 0.45 + extra
            for index in 0..<10 {
                let angle = -.pi / 2 + CGFloat(index) * .pi / 5
                let distance = index % 2 == 0 ? outer : inner
                let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
                if index == 0 {
                    cg.move(to: point)
                } else {
                    cg.addLine(to: point)
                }
            }
            cg.closePath()
            cg.fillPath()

        case .ring:
            cg.setLineWidth(radius * 0.3 + extra * 2)
            cg.strokeEllipse(in: circle(center, radius * 0.72))
        }
        cg.restoreGState()
    }

    // MARK: - Helpers

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }

    private static func gradient(_ stops: [(color: CGColor, location: CGFloat)]) -> CGGradient {
        let colors = stops.map { $0.color } as CFArray
        let locations = stops.map { $0.location }
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) else {
            fatalError()
        }
        return gradient
    }

    private static func render(_ size: CGSize, _ draw: (CGContext) -> Void) -> SKTexture {
        let safe = CGSize(width: max(size.width, 1), height: max(size.height, 1))
        let image = UIGraphicsImageRenderer(size: safe).image { context in
            draw(context.cgContext)
        }
        return SKTexture(image: image)
    }
}
