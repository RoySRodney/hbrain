import SwiftUI

/// Artwork is drawn in a 100-point-wide coordinate space, including clipped edge bursts.
struct FireworkPrint {
    let suit: Note.Suit
    let original: Bool
    let dark: Bool

    private func rgb(_ hex: Int) -> Color {
        Color(red: Double(hex >> 16) / 255, green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }

    private var inks: [Color] {
        switch suit {
        case .red: original ? [rgb(0xff8557), rgb(0xf4523b)] : [rgb(0xff3755), rgb(0xff764b)]
        case .blue: original ? [rgb(0x9fe5ff), rgb(0x59bbef)] : [rgb(0x1ad9ff), rgb(0x00a4ff)]
        case .green: original ? [rgb(0xd0ef53), rgb(0x93c63c)] : [rgb(0x27efa2), rgb(0xb4eb53)]
        case .yellow: [rgb(0xffed54), rgb(0xffbf43)]
        case .white: [rgb(0xfffaf0), rgb(0xcfdfff)]
        case .black: [rgb(0x141128), rgb(0xc7b5eb)]
        case .multi: [rgb(0xff5366), rgb(0xffbd3c), rgb(0xffef68), rgb(0x45dc96), rgb(0x44dafa), rgb(0xc798ff)]
        }
    }

    var indexColor: Color {
        switch suit {
        case .black: rgb(0xe0d5f6)
        case .multi: rgb(0xffde9c)
        default: inks[0].opacity(dark ? 0.9 : 1)
        }
    }

    private typealias Burst = (x: CGFloat, y: CGFloat, radius: CGFloat)

    private func layout(_ rank: Note.Rank) -> [Burst] {
        // The printed deck builds a compact diagonal bouquet. The luminous deck
        // spreads successive shells toward and beyond the edges of the card.
        switch (original, rank) {
        case (true, .one): [(50, 0.50, 37)]
        case (true, .two): [(65, 0.39, 21), (34, 0.60, 26)]
        case (true, .three): [(66, 0.36, 20), (31, 0.45, 17), (49, 0.64, 24)]
        case (true, .four): [(49, 0.32, 16), (72, 0.48, 18), (28, 0.46, 15), (39, 0.64, 23)]
        case (true, .five): [(67, 0.31, 15), (31, 0.39, 16), (73, 0.58, 15),
                             (36, 0.67, 17), (51, 0.48, 22)]
        case (false, .one): [(50, 0.50, 43)]
        case (false, .two): [(40, 0.46, 35), (98, 0.67, 27)]
        case (false, .three): [(51, 0.36, 34), (2, 0.67, 27), (98, 0.67, 27)]
        case (false, .four): [(34, 0.36, 24), (97, 0.40, 23), (2, 0.67, 24), (62, 0.68, 31)]
        case (false, .five): [(50, 0.20, 20), (9, 0.43, 23), (91, 0.43, 23),
                              (23, 0.72, 21), (64, 0.68, 26)]
        }
    }

    func draw(in context: inout GraphicsContext, size: CGSize, rank: Note.Rank) {
        guard size.width > 0 else { return }
        let scale = size.width / 100
        context.scaleBy(x: scale, y: scale)
        let height = size.height / scale
        let bounds = CGRect(x: 0, y: 0, width: 100, height: height)
        if original {
            printedSky(in: &context, bounds: bounds)
        } else {
            let center = CGPoint(x: 50, y: height / 2)
            let sky = dark ? [0x345579, 0x263c63, 0x201935] : [0x467caa, 0x304c82, 0x23163e]
            context.fill(Path(bounds), with: .radialGradient(Gradient(colors: sky.map(rgb)),
                         center: center, startRadius: 2, endRadius: height * 0.54))
        }

        let colors = inks
        context.opacity = dark ? 0.87 : 1
        for (index, burst) in layout(rank).enumerated() {
            var shell = context
            shell.translateBy(x: burst.x, y: burst.y * height)
            shell.scaleBy(x: burst.radius, y: burst.radius)
            if original {
                printedShell(in: &shell, colors: colors, seed: index + rank.rawValue * 13)
            } else {
                luminousShell(in: &shell, colors: colors)
            }
        }
    }

    private func printedSky(in context: inout GraphicsContext, bounds: CGRect) {
        let sky = dark ? [0x423458, 0x624573, 0x423056] : [0x563674, 0x926496, 0x583673]
        context.fill(Path(bounds), with: .linearGradient(Gradient(colors: sky.map(rgb)),
                     startPoint: .zero, endPoint: CGPoint(x: 0, y: bounds.height)))

        // Broken horizontal brush strokes and flecks give the purple ink a paper grain.
        var grain = Path()
        for i in 1...350 {
            let x = noise(i) * 100
            let y = noise(i + 372) * bounds.height
            grain.move(to: CGPoint(x: x, y: y))
            grain.addLine(to: CGPoint(x: x + noise(i + 781) * 7, y: y - 0.14))
        }
        context.stroke(grain, with: .color(.white.opacity(0.13)), lineWidth: 0.23)

        for inverted in [false, true] {
            var edge = context
            if inverted {
                edge.translateBy(x: 100, y: bounds.height)
                edge.rotate(by: .degrees(180))
            }
            // Swept roofline and its hanging ornament.
            let shadow = rgb(0x241733).opacity(0.58)
            var roof = Path()
            roof.move(to: CGPoint(x: 26, y: 0))
            roof.addLine(to: CGPoint(x: 92, y: 0))
            roof.addQuadCurve(to: CGPoint(x: 18, y: 26), control: CGPoint(x: 54, y: 27))
            roof.addQuadCurve(to: CGPoint(x: 26, y: 0), control: CGPoint(x: 33, y: 19))
            edge.fill(roof, with: .color(shadow))
            var cord = Path()
            cord.move(to: CGPoint(x: 24, y: 25))
            cord.addLine(to: CGPoint(x: 24, y: 40))
            edge.stroke(cord, with: .color(shadow), lineWidth: 0.65)
            edge.fill(disc(CGPoint(x: 24, y: 35), 1.65), with: .color(rgb(0xf5c171)))
            for i in 0..<18 {
                let x = CGFloat(i) * 2.4 + 30
                let y = 24 - (x - 30) * 0.27 - pow((x - 30) / 19, 2)
                edge.fill(disc(CGPoint(x: x, y: y), 0.48), with: .color(rgb(0xd2ab76).opacity(0.65)))
            }
        }
    }

    private func polar(_ radius: CGFloat, _ angle: CGFloat) -> CGPoint {
        CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
    }

    private func disc(_ center: CGPoint, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                               width: 2 * radius, height: 2 * radius))
    }

    private func noise(_ seed: Int) -> CGFloat {
        let value = sin(CGFloat(seed) * 12.9898) * 43758.5453
        return value - floor(value)
    }

    private func printedShell(in context: inout GraphicsContext, colors: [Color], seed: Int) {
        let count: Int = switch suit {
        case .white: 52
        case .green: 24
        case .blue: 11
        case .yellow: 18
        case .red: 32
        case .black, .multi: 26
        }
        let tau = CGFloat.pi * 2
        for i in 0..<count {
            let key = seed * 101 + i
            let angle = tau * CGFloat(i) / CGFloat(count) + noise(seed) * 0.4
            let color = colors[i % colors.count]
            let reach = 0.76 + noise(key) * 0.26
            var stroke = Path()
            switch suit {
            case .blue:
                // Tapering streams fall from the top of the blue fountain.
                let side = CGFloat(i) / CGFloat(count - 1) * 2 - 1
                let base = CGPoint(x: side * 0.13, y: -0.64)
                let end = CGPoint(x: side * 0.99, y: reach - abs(side) * 0.32)
                stroke.move(to: base)
                stroke.addQuadCurve(to: end, control: CGPoint(x: side * 0.93 - 0.20, y: -0.44))
                stroke.addQuadCurve(to: base, control: CGPoint(x: side * 0.93 + 0.05, y: -0.54))
                context.fill(stroke, with: .color(color.opacity(0.82)))
                context.fill(disc(end, 0.025), with: .color(colors[0]))
            case .red:
                // A loose cloud of vermilion sparks, with a second smaller crown.
                for j in 0..<6 {
                    let distance = (0.18 + CGFloat(j) * 0.15) * reach
                    let point = polar(distance, angle + noise(key + j) * 0.11)
                    let radius = 0.019 + 0.033 * noise(key * 6 + j)
                    context.fill(disc(point, radius), with: .color(colors[(i + j) % 2]))
                }
            case .green:
                let end = reach * (i.isMultiple(of: 2) ? 1 : 0.63)
                stroke.move(to: polar(0.07, angle - 0.20))
                stroke.addLine(to: polar(end, angle))
                stroke.addLine(to: polar(0.16, angle + 0.16))
                context.fill(stroke, with: .color(color))
            case .yellow:
                let end = polar(reach, angle)
                stroke.move(to: polar(0.13, angle))
                stroke.addQuadCurve(to: end, control: polar(0.67, angle - 0.14))
                context.stroke(stroke, with: .color(color.opacity(0.70)), lineWidth: 0.019)
                context.fill(disc(end, 0.046), with: .color(color))
                context.fill(disc(polar(0.52, angle), 0.039), with: .color(colors[0]))
                context.fill(disc(polar(reach * 1.18, angle + 0.13), 0.027), with: .color(colors[1]))
            case .white, .black, .multi:
                let offset: CGFloat = suit == .multi ? 0.33 : 0.035
                let end = polar(reach, angle + offset)
                stroke.move(to: polar(suit == .black ? 0.44 : 0.12, angle))
                stroke.addQuadCurve(to: end, control: polar(0.65, angle))
                context.stroke(stroke, with: .color(color), lineWidth: suit == .white ? 0.024 : 0.042)
                context.fill(disc(end, 0.029), with: .color(color))
            }
        }
    }

    private func luminousShell(in context: inout GraphicsContext, colors: [Color]) {
        let glow = suit == .black ? colors[1] : colors[0]
        context.fill(disc(.zero, 1.14), with: .radialGradient(
            Gradient(colors: [glow.opacity(0.25), glow.opacity(0.10), .clear]),
            center: .zero, startRadius: 0, endRadius: 1.14))

        // Each ring is a band of separate sparks. Short bands read as dotted circles.
        func ring(_ count: Int, _ inner: CGFloat, _ outer: CGFloat, _ width: CGFloat,
                  _ color: Color, phase: CGFloat = 0) {
            var marks = Path()
            for i in 0..<count {
                let angle = (CGFloat(i) + phase) * 2 * .pi / CGFloat(count)
                marks.move(to: polar(inner, angle))
                marks.addLine(to: polar(outer, angle))
            }
            context.stroke(marks, with: .color(color),
                           style: StrokeStyle(lineWidth: width, lineCap: .round))
        }

        let primary = colors[0]
        let secondary = colors[1]
        switch suit {
        case .white:
            ring(12, 0.09, 0.21, 0.049, primary)
            ring(24, 0.32, 0.54, 0.038, primary)
            ring(24, 0.66, 0.94, 0.046, primary)
            ring(24, 0.74, 0.83, 0.022, secondary, phase: 0.5)
        case .green:
            ring(24, 0.17, 0.95, 0.047, primary)
            ring(24, 0.39, 0.84, 0.028, secondary, phase: 0.5)
            ring(24, 0.90, 0.96, 0.045, secondary)
        case .yellow:
            for i in 1...8 {
                let r = CGFloat(i) * 0.116
                ring(i * 7, r, r + 0.014, i == 8 ? 0.057 : 0.041,
                     i.isMultiple(of: 2) ? primary : secondary, phase: CGFloat(i) * 0.18)
            }
        case .red:
            ring(12, 0.12, 0.18, 0.05, secondary)
            ring(24, 0.31, 0.43, 0.048, primary)
            ring(24, 0.53, 0.69, 0.055, primary, phase: 0.5)
            ring(24, 0.77, 0.97, 0.049, primary)
            ring(24, 0.86, 0.88, 0.035, secondary, phase: 0.5)
        case .blue:
            ring(18, 0.24, 0.36, 0.035, primary)
            ring(24, 0.46, 0.58, 0.046, secondary)
            ring(24, 0.64, 0.73, 0.045, primary)
            ring(24, 0.84, 0.95, 0.052, primary)
            ring(24, 0.81, 0.84, 0.042, rgb(0xdf6abe), phase: 0.5)
        case .black:
            ring(20, 0.29, 0.36, 0.04, secondary)
            ring(32, 0.48, 0.91, 0.069, primary)
            ring(32, 0.72, 0.95, 0.025, secondary, phase: 0.5)
        case .multi:
            for (i, color) in colors.enumerated() {
                let r = 0.13 + CGFloat(i) * 0.15
                ring(12 + i * 4, r, r + 0.10, 0.052, color, phase: CGFloat(i) * 0.25)
            }
        }
    }
}
