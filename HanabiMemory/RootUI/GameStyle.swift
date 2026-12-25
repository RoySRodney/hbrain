import SwiftUI

enum GameStyle {
    static let cardAspectRatio: CGFloat = 0.707
    static let cardShape = RoundedRectangle(cornerRadius: 8)
    static let toolbarOpacity = 0.56
    static let transition: Animation = .default
    static let drag: Animation = .spring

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
