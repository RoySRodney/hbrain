import SwiftUI
import TipKit

struct CardFrames: PreferenceKey {
    static let defaultValue: [Card.ID: CGRect] = [:]

    static func reduce(value: inout [Card.ID: CGRect], nextValue: () -> [Card.ID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct HintDrag {
    let selection: HintSelection
    let location: CGPoint
    var target: Card.ID?
}

struct GameView: View {
    let gameModel: GameModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drop: HintDrop?
    @State private var dropCount = 0
    @State private var cardFrames: [Card.ID: CGRect] = [:]
    @State private var drag: HintDrag?
    @Namespace private var cardNamespace
    @State private var interaction: GameInteraction = .idle
    @State private var tips = TipGroup {
        IntroTip()
        PlayACardTip()
        ChopTip()
    }

    var body: some View {
        ZStack {
            GameHandView(interaction: $interaction, gameViewNamespace: cardNamespace,
                         tips: tips, drag: drag, cardFrames: cardFrames)
                .onPreferenceChange(CardFrames.self) { cardFrames = $0 }

            if case .editing(let card, let editId) = interaction {
                FocusedCardView(
                    gameViewNamespace: cardNamespace,
                    onDismiss: { edited in
                        guard case .editing(let current, _) = interaction, current.id == edited.id else { return }
                        withAnimation(GameStyle.transition) {
                            gameModel.updateCard(card: edited)
                            interaction = .idle
                        }
                    },
                    focusCard: card
                )
                // A new card needs its own draft even while the previous editor is animating out.
                .id(editId)
                .padding(.vertical)
            }
        }
        .padding(.horizontal)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .opacity(gameModel.handCardIDs.isEmpty ? 0 : 1)
        .safeAreaInset(edge: .top, spacing: 0) {
            topBar
                .opacity(drag == nil ? 1 : 0)
                .overlay {
                    if let drag {
                        HStack(spacing: 10) {
                            HintSymbol(hint: drag.selection.hint)
                                .background(.background, in: Circle())
                                .accessibilityLabel(drag.selection.hint.description)
                            Divider().frame(height: 16)
                            if drag.selection.allowed.isEmpty {
                                Text("No eligible cards. Release to cancel.")
                            } else if let target = drag.target {
                                let count = drag.selection.quickHintCards(for: target).count
                                Text(count == 1 ? "Release to hint" : "Release to hint \(count) cards")
                            } else {
                                Text("Drop on a card")
                            }
                        }
                        .font(.subheadline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.regularMaterial, in: Capsule())
                        .allowsHitTesting(false)
                    }
                }
                .animation(.easeOut(duration: 0.15), value: drag != nil)
        }
        .overlay {
            if let drag {
                GeometryReader { proxy in
                    let location = drag.location
                    let frame = proxy.frame(in: .global)
                    let y = location.y - frame.minY
                    HintPointer(drag: drag, showBadge: y > HintPointer.badgeThreshold)
                        .position(x: location.x - frame.minX, y: y)
                }
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .overlay {
            if let drop, !reduceMotion {
                GeometryReader { proxy in
                    let frame = proxy.frame(in: .global)
                    let startY = drop.start.y - frame.minY
                    let badgeOffset = startY > HintPointer.badgeThreshold ? HintPointer.badgeOffset : 0
                    HintSymbol(hint: drop.hint)
                        .padding(7)
                        .background(.regularMaterial, in: Circle())
                        .scaleEffect(drop.arrived ? 0.25 : 1.12)
                        .opacity(drop.arrived ? 0 : 1)
                        .position(
                            x: (drop.arrived ? drop.end.x : drop.start.x) - frame.minX,
                            y: drop.arrived ? drop.end.y - frame.minY : startY - badgeOffset
                        )
                        .onAppear {
                            withAnimation(.easeIn(duration: 0.22)) {
                                self.drop?.arrived = true
                            } completion: {
                                if self.drop?.id == drop.id { self.drop = nil }
                            }
                        }
                }
                .id(drop.id)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: dropCount)
        .sensoryFeedback(.impact(weight: .light), trigger: drag != nil) { _, active in active }
        .sensoryFeedback(.selection, trigger: drag?.target) { _, target in target != nil }
        .background {
            Image(.Theme.festivalSky)
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .onTapGesture {
                    guard interaction.departingCardID == nil else { return }
                    withAnimation(GameStyle.transition) { interaction = .idle }
                }
        }
        .foregroundStyle(Color(.Theme.primaryText))
        .tint(Color(.Theme.primaryButtonBackground))
        .animation(.default, value: interaction.selection?.hint)
        .environment(gameModel)
        .overlay { TipView(tips.currentTip as? IntroTip) }
    }

    private var topBar: some View {
        HStack {
            if interaction.isIdle {
                GameToolbar(gameModel: gameModel)
            } else {
                if let selection = interaction.selection {
                    @Bindable var draft = selection
                    Toggle(
                        selection.marksCards ? "Marking touched cards" : "Not marking touched cards",
                        isOn: $draft.marksCards
                    )
                    .fixedSize()
                    .padding([.top, .leading])
                }
                Spacer()
            }
        }
        .gameToolbarStyle()
    }

    @ViewBuilder private var bottomBar: some View {
        if case .editing = interaction {
            EmptyView()
        } else {
            BottomActionBarView(interaction: $interaction, tips: tips,
                                cardFrames: cardFrames, drag: $drag) { hint, point, id in
                dropCount += 1
                guard !reduceMotion, let frame = cardFrames[id] else { return }
                drop = HintDrop(hint: hint, start: point, end: CGPoint(x: frame.midX, y: frame.midY))
            }
            .disabled(interaction.departingCardID != nil)
        }
    }
}

private struct HintDrop: Identifiable {
    let id = UUID()
    let hint: Note.ExplicitHint
    let start: CGPoint
    let end: CGPoint
    var arrived = false
}

private struct HintPointer: View {
    static let badgeThreshold: CGFloat = 115
    static let badgeOffset: CGFloat = 58

    let drag: HintDrag
    let showBadge: Bool

    var body: some View {
        let ready = drag.target != nil
        ZStack {
            Circle()
                .stroke(.black.opacity(0.45), lineWidth: 6)
            Circle()
                .stroke(.white, style: StrokeStyle(lineWidth: 3, dash: ready ? [] : [6, 4]))
            Circle()
                .fill(.white)
                .frame(width: 6, height: 6)

            if showBadge {
                Capsule()
                    .fill(.white)
                    .frame(width: 3, height: 14)
                    .offset(y: -31)
                HintSymbol(hint: drag.selection.hint)
                    .padding(7)
                    .background(.regularMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .scaleEffect(ready ? 1.12 : 1)
                    .offset(y: -Self.badgeOffset)
            }
        }
        .frame(width: 50, height: 50)
        .shadow(color: .black.opacity(0.35), radius: 3, y: 2)
        .animation(.snappy(duration: 0.15), value: ready)
    }
}
