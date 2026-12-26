//
//  SwipeableViewModifier.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 05.05.25.
//

import SwiftUI

struct SwipeableViewModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @GestureState private var pressing = false
    @State private var moved = false
    @State private var inspecting = false
    @State private var dragOffset: CGSize = .zero
    @State private var leaving = false

    let triggerOnPress: () -> Void
    let removeViewOnSwipeUp: () -> Void
    var slotBottom: CGFloat = 500
    var inspect: (Bool) -> Void = { _ in }
    var moveInspection: (CGPoint) -> Void = { _ in }

    func body(content: Content) -> some View {
        content
            .shadow(radius: (pressing || leaving) && !inspecting ? 12 : 0)
            .scaleEffect((pressing || leaving) && !inspecting ? 1.05 : 1)
            .animation(reduceMotion ? nil : .spring, value: pressing)
            .offset(x: dragOffset.width, y: leaving && !reduceMotion ? -slotBottom - 48 : dragOffset.height)
            .opacity(leaving && reduceMotion ? 0 : 1)
            .transaction(value: leaving) { transaction in
                guard leaving else { return }
                // Keep the same card in the hand until its final frame has left the screen.
                transaction.addAnimationCompletion(criteria: .removed) {
                    removeViewOnSwipeUp()
                }
            }
            .animation(reduceMotion ? .easeOut(duration: 0.12) : .linear(duration: 0.2), value: leaving)
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .global)
                .updating($pressing) { _, down, _ in down = true }
                .onChanged { value in
                    if inspecting {
                        moveInspection(value.location)
                        return
                    }
                    let delta = value.translation
                    if hypot(delta.width, delta.height) > 12 { moved = true }
                    if moved {
                        dragOffset = CGSize(width: delta.width.softClamped(in: -20..<20),
                                            height: delta.height.softClamped(in: -200..<20))
                    }
                }
                .onEnded { value in
                    guard !inspecting else { return }
                    if !moved {
                        triggerOnPress()
                    } else if (value.predictedEndTranslation.height < -400 && value.translation.height < -50)
                                || value.translation.height < -200 {
                        leaving = true
                    }
                })
            .allowsHitTesting(!leaving)
            .task(id: pressing && !moved) {
                guard pressing, !moved else { return }
                do { try await Task.sleep(for: .milliseconds(160)) } catch { return }
                guard !Task.isCancelled, pressing, !moved else { return }
                inspecting = true
                inspect(true)
            }
            .onChange(of: pressing) { _, down in
                guard !down else { return }
                if inspecting { inspect(false) }
                inspecting = false
                moved = false
                if !leaving { dragOffset = .zero }
            }
            .onDisappear { if inspecting { inspect(false) } }
            .rotation3DEffect(.degrees(Double(dragOffset.width / 10)), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(-Double(dragOffset.height.clamped(in: -5..<20) / 10)), axis: (x: 1, y: 0, z: 0))
            .zIndex(pressing || leaving ? 1 : 0)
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
