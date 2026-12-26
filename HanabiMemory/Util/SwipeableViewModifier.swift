//
//  SwipeableViewModifier.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 05.05.25.
//

import SwiftUI

struct SwipeableViewModifier: ViewModifier {
    @GestureState private var pressing = false
    @State private var moved = false
    @State private var inspecting = false
    @State private var dragOffset: CGSize = .zero

    let triggerOnPress: () -> Void
    let removeViewOnSwipeUp: () -> Void
    var inspect: (Bool) -> Void = { _ in }
    var moveInspection: (CGPoint) -> Void = { _ in }

    func body(content: Content) -> some View {
        content
            .shadow(radius: pressing && !inspecting ? 12 : 0)
            .scaleEffect(pressing && !inspecting ? 1.05 : 1)
            .offset(dragOffset)
            .animation(.spring, value: pressing)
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
                        withAnimation { removeViewOnSwipeUp() }
                    }
                })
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
                dragOffset = .zero
            }
            .onDisappear { if inspecting { inspect(false) } }
            .rotation3DEffect(.degrees(Double(dragOffset.width / 10)), axis: (x: 0, y: 1, z: 0))
            .rotation3DEffect(.degrees(-Double(dragOffset.height.clamped(in: -5..<20) / 10)), axis: (x: 1, y: 0, z: 0))
            .zIndex(pressing ? 1 : 0)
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
