//
//  ImplicitNoteView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct ImplicitNoteView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let ranks: [Note.Rank]
    let suites: [Note.Suite]
    var condition: NoteCondition? = nil

    private var orderedSuites: [Note.Suite] {
        Note.Suite.allCases.filter { suites.contains($0) }
    }

    var body: some View {
        HStack {
            if let condition {
                Text(String(condition.label.prefix(2)) + " ? ")
            }
            ForEach(ranks, id: \.self) {
                Text($0.description)
                    .font(.caption)
                    .fontWeight(.semibold)
            }

            Spacer()

            ForEach(orderedSuites, id: \.self) {
                $0
                    .icon
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 20)
            }

        }
        .minimumScaleFactor(0.4)
        .padding(8)
        .foregroundStyle(orderedSuites.first == .black ? Color.white : .black)
        .background {
            AuroraBackground(weights: SuitWeights(suites))
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.6), value: suites)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

// One animatable width per suit keeps interrupted transitions continuous.
private struct SuitWeights: VectorArithmetic {
    var values = SIMD8<Double>.zero

    init(_ suites: [Note.Suite] = []) {
        for suite in suites {
            values[suite.rawValue - 1] = 1
        }
    }

    static let zero = Self()
    static func + (lhs: Self, rhs: Self) -> Self {
        var result = lhs
        result.values += rhs.values
        return result
    }

    static func - (lhs: Self, rhs: Self) -> Self {
        var result = lhs
        result.values -= rhs.values
        return result
    }

    mutating func scale(by rhs: Double) { values *= rhs }
    var magnitudeSquared: Double { (values * values).sum() }
}

private struct AuroraBackground: View, Animatable {
    var weights: SuitWeights
    var animatableData: SuitWeights {
        get { weights }
        set { weights = newValue }
    }

    var body: some View {
        let active = Note.Suite.allCases.filter { weights.values[$0.rawValue - 1] > 0 }
        if active.count > 1 {
            let row = palette(active)
            MeshGradient(
                width: Self.columns, height: Self.rows,
                points: Self.points,
                colors: Array(repeating: row, count: Self.rows).flatMap { $0 },
                colorSpace: .perceptual
            )
            .overlay {
                RadialGradient(
                    colors: [.white.opacity(0.24), .clear],
                    center: UnitPoint(x: 0.58, y: 0.32),
                    startRadius: 0, endRadius: 55
                )
                .blendMode(.screen)
                Self.grain
            }
        } else {
            active.first?.color ?? Color.clear
        }
    }

    // As a suit fades, its neighbors move toward its former center.
    private func palette(_ active: [Note.Suite]) -> [Color] {
        let total = weights.values.sum()
        var start = 0.0
        let bands = active.map { suite in
            let width = weights.values[suite.rawValue - 1]
            defer { start += width }
            return (color: suite.color, center: start + width / 2, width: width)
        }

        return (0..<Self.columns).map { column in
            let x = Double(column) * total / Double(Self.columns - 1)
            var color = Color.clear
            var sum = 0.0
            for band in bands {
                let distance = x - band.center
                let influence = band.width * exp(-4 * distance * distance)
                sum += influence
                color = color.mix(with: band.color, by: influence / sum, in: .perceptual)
            }
            return color
        }
    }

    private static let columns = 21
    private static let rows = 9
    private static let points: [SIMD2<Float>] = {
        var result: [SIMD2<Float>] = []
        for row in 0..<rows {
            let y = Float(row) / Float(rows - 1)
            for column in 0..<columns {
                let x = Float(column) / Float(columns - 1)
                result.append(swirledPoint(x: x, y: y))
            }
        }
        return result
    }()

    private static func swirledPoint(x: Float, y: Float) -> SIMD2<Float> {
        let dx = x - 0.58
        let dy = y - 0.43
        let radiusSquared = dx * dx + dy * dy
        let falloff = max(0, 1 - radiusSquared / 0.16)
        let angle = 1.65 * falloff * falloff
        let u = falloff > 0 ? 0.58 + dx * cos(angle) - dy * sin(angle) : x
        let v = falloff > 0 ? 0.43 + dx * sin(angle) + dy * cos(angle) : y
        return [u + 1.25 * (v - 0.5) * u * (1 - u), v]
    }

    // Fixed seed keeps the texture still while the colors move.
    private static var grain: some View {
        Canvas { context, size in
            var seed: UInt32 = 42
            func sample() -> CGFloat {
                seed = seed &* 1664525 &+ 1013904223
                return CGFloat(seed) / CGFloat(UInt32.max)
            }
            var dots = Path()
            for _ in 0..<Int(size.width * size.height / 5) {
                dots.addRect(CGRect(x: sample() * size.width, y: sample() * size.height,
                                    width: 0.65, height: 0.65))
            }
            context.fill(dots, with: .color(.white.opacity(0.13)))
        }
    }
}

#Preview {
    @Previewable @State var showYellow = true
    VStack {
        ImplicitNoteView(ranks: [.one], suites: [.white], condition: .finesse)
        ImplicitNoteView(ranks: [.two], suites: [.black, .yellow])
        ImplicitNoteView(
            ranks: [.four],
            suites: showYellow ? [.green, .blue, .yellow, .red] : [.green, .blue, .red]
        )
        Button("Toggle yellow") { showYellow.toggle() }
        ImplicitNoteView(ranks: [.three], suites: [.green, .white, .blue])
        ImplicitNoteView(ranks: [.three, .four], suites: [.green])
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
