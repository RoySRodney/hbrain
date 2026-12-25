import SwiftUI

enum CardSwipe {
    static let distance: CGFloat = 200
    static let minimumFlick: CGFloat = 50
    static let projectedDistance: CGFloat = 400

    static func shouldPlay(translation: CGSize, predictedHeight: CGFloat) -> Bool {
        let rise = -translation.height
        guard rise > abs(translation.width) else { return false }
        return rise > distance || (rise > minimumFlick && predictedHeight < -projectedDistance)
    }
}

struct SwipeableViewModifier: ViewModifier {
    @GestureState private var drag: DragGesture.Value?
    let triggerOnPress: () -> Void
    let removeViewOnSwipeUp: () -> Void

    private var offset: CGSize {
        guard let drag else { return .zero }
        return CGSize(
            width: drag.translation.width.softClamped(in: -20..<20),
            height: drag.translation.height.softClamped(in: -CardSwipe.distance..<20)
        )
    }

    private func ready(_ value: DragGesture.Value) -> Bool {
        CardSwipe.shouldPlay(translation: value.translation, predictedHeight: value.predictedEndTranslation.height)
    }

    func body(content: Content) -> some View {
        content
            .contentShape(Rectangle())
            .shadow(radius: drag == nil ? 0 : 12)
            .scaleEffect(drag == nil ? 1 : 1.2)
            .offset(offset)
            .rotation3DEffect(.degrees(offset.width / 10), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(-offset.height.clamped(in: -5..<20) / 10), axis: (x: 1, y: 0, z: 0))
            .animation(GameStyle.drag, value: drag == nil)
            .sensoryFeedback(.selection, trigger: drag.map(ready) == true) { _, crossed in crossed }
            .gesture(
                DragGesture(minimumDistance: 10, coordinateSpace: .global)
                    .updating($drag) { value, state, _ in state = value }
                    .onEnded { value in
                        guard ready(value) else { return }
                        withAnimation(GameStyle.transition) { removeViewOnSwipeUp() }
                    }
                    .exclusively(before: TapGesture().onEnded {
                        withAnimation(GameStyle.transition) { triggerOnPress() }
                    })
            )
            .zIndex(drag == nil ? 0 : 1)
    }
}
