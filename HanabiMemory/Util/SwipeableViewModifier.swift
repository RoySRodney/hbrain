//
//  SwipeableViewModifier.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 05.05.25.
//

import SwiftUI

struct SwipeableViewModifier: ViewModifier {
    /// Long press gesture successful
    @State private var isActive = false
    /// Any press in progress
    @State private var isPressed = false

    @State private var dragOffset: CGSize = .zero
    @GestureState private var isDetectingLongPress = false
    @State private var activeDragStartPosition: CGPoint = .zero

    @State private var isLeaving = false

    let triggerOnPress: () -> Void
    let removeViewOnSwipeUp: () -> Void

    func body(content: Content) -> some View {
        content
            .shadow(radius: isPressed ? 12 : 0)
            .scaleEffect(isPressed ? 1.2 : 1.0)
            .offset(dragOffset)
            .animation(.spring, value: isPressed)
            .onLongPressGesture(minimumDuration: 0.8) {
                print("Performed")
                self.isActive = true
            } onPressingChanged: { state in
                print("Changed: \(state)")
                withAnimation {
                    self.isPressed = state
                    if !state && !isLeaving {
                        if (-20..<20).contains(dragOffset.width) &&
                            (-20..<20).contains(dragOffset.height) {
                            triggerOnPress()
                        }
                        self.isActive = false
                        dragOffset = .zero
                    }
                }
            }
            .simultaneousGesture(dragGesture)
            .rotation3DEffect(
                .degrees(Double(dragOffset.width / 10)),
                axis: (x: 0, y: 1, z: 0)
            )
            .rotation3DEffect(
                .degrees(-Double(dragOffset.height.clamped(in: -5..<20) / 10)),
                axis: (x: 1, y: 0, z: 0)
            )
            .zIndex(isPressed ? 1 : 0)
    }

    var dragGesture: some Gesture {
        DragGesture()
            .onChanged { dragValue in
                if dragOffset == .zero && isPressed {
                    activeDragStartPosition = dragValue.location
                }
                if isPressed && !isLeaving {
                    dragOffset = CGSize(
                        width: dragValue.translation.width.softClamped(in: -20..<20),
                        height: dragValue.translation.height.softClamped(in: -200..<20)
                    )
                    if (dragValue.predictedEndTranslation.height < -400 && dragValue.translation.height < -50) || dragValue.translation.height < -200 {
                        withAnimation {
                            isLeaving = true
                            dragOffset = CGSize (width: 0, height: -500)
                            removeViewOnSwipeUp()
                        }
                    }
                }
            }
    }
}

#Preview {
    Color.blue
        .frame(width: 100, height: 200)
        .modifier(
            SwipeableViewModifier{
            } removeViewOnSwipeUp: {
            }
        )
}
