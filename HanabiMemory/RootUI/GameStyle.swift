import SwiftUI

enum GameStyle {
    static let cardAspectRatio: CGFloat = 0.707
    static let cardShape = RoundedRectangle(cornerRadius: 8)
    static let toolbarOpacity = 0.56
    static let transition: Animation = .default

    static func selection(opacity: Double) -> some View {
        cardShape.fill(Color(.Theme.primaryButtonBackground).opacity(opacity))
    }
}

extension View {
    func gameToolbarStyle() -> some View {
        padding(.horizontal, 12)
            .background(Color(.Theme.background).opacity(GameStyle.toolbarOpacity), in: Capsule())
            .padding(.vertical, 6)
    }
}

struct CardChangeHighlight: View {
    var negative = false

    var body: some View {
        GameStyle.cardShape
            .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 3, dash: negative ? [5, 4] : []))
            .padding(-3)
            .overlay(alignment: .topTrailing) {
                Image(systemName: negative ? "minus.circle.fill" : "checkmark.circle.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color.accentColor)
                    .offset(x: 6, y: -6)
            }
            .allowsHitTesting(false)
    }
}
