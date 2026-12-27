import SwiftUI
import TipKit

struct GameHandView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(SettingsModel.self) private var settingsModel
    @Environment(GameModel.self) private var gameModel
    @Binding var interaction: GameInteraction
    let gameViewNamespace: Namespace.ID
    let tips: TipGroup
    let drag: HintDrag?
    let cardFrames: [Card.ID: CGRect]
    let expanded: Bool
    let undoPreview: GameModel.RoundState?
    @State private var inspected: Card?

    var body: some View {
        let previewHand = undoPreview.map { state in state.handCardIDs.map { state.cards[$0] } }
        let hand = previewHand ?? interaction.selection.map { selection in
            gameModel.previewHint(selection.hint, cardIDs: selection.selected,
                                  touchCards: selection.marksCards, addNegativeHints: selection.addNegativeHints)
        } ?? gameModel.hand
        let cards = settingsModel.cardOrderSetting == .chopRight ? Array(hand.reversed()) : hand

        let eligible = cards.filter { drag?.selection.allowed.contains($0.id) == true }.map(\.id)

        let nearest = approachingCard(in: eligible)
        let recipients = drag.flatMap { hint in
            hint.target.map { hint.selection.quickHintCards(for: $0) }
        } ?? []

        HStack(alignment: .bottom) {
            ForEach(cards) { card in
                let targeted = recipients.contains(card.id)
                let departing = interaction.departingCardID == card.id
                VStack(spacing: 5) {
                    optionalCardChopContent(card: card, previewHand: previewHand)
                        .opacity(drag == nil && !departing ? 1 : 0)
                        .animation(.easeOut(duration: 0.15), value: drag != nil)
                    optionalCardStartingHandContent(card: card)
                        .opacity(departing ? 0 : 1)

                    if case .editing(let focused, _) = interaction, focused.id == card.id {
                        // Reserve the slot without registering a second matched geometry source.
                        CardView(card: card).hidden()
                    } else {
                        RevealingCard(
                            card: card,
                            confirmedCard: interaction.selection != nil && undoPreview == nil
                                ? gameModel.cards[card.id] : nil
                        )
                            .modifier(SwipeableViewModifier(
                                triggerOnPress: {
                                    focus(card)
                                },
                                removeViewOnSwipeUp: {
                                    guard interaction.isIdle, !expanded, undoPreview == nil, drag == nil else { return }
                                    dismissCard(card.id, swiped: true)
                                },
                                leaving: departing,
                                inspect: { showing in
                                    inspected = showing ? card : nil
                                },
                                moveInspection: { point in
                                    guard let next = cards.first(where: { cardFrames[$0.id]?.contains(point) == true }),
                                          next.id != inspected?.id else { return }
                                    inspected = next
                                }
                            ))
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("card.\(card.id)")
                            .accessibilityLabel("Card \(card.id + 1)")
                            .accessibilityHint("Hold to see possible identities, then slide across the hand.")
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction {
                                focus(card)
                            }
                            .accessibilityHidden(!interaction.isIdle)
                            .allowsHitTesting(interaction.isIdle)
                            .overlay {
                                GameStyle.selection(opacity: 0.16)
                                    .overlay(GameStyle.cardShape.strokeBorder(.tint, lineWidth: 3))
                                    .shadow(color: Color(.Theme.primaryButtonBackground).opacity(0.65), radius: 6)
                                    .opacity(targeted || inspected?.id == card.id ? 1 : 0)
                                    .animation(.easeOut(duration: 0.12), value: targeted)
                                    .allowsHitTesting(false)
                            }
                            .compositingGroup()
                            .opacity(drag?.selection.allowed.contains(card.id) == false ? 0.55 : 1)
                            .animation(.easeOut(duration: 0.16), value: drag != nil)
                            .modifier(HintLift(
                                order: reduceMotion ? nil : eligible.firstIndex(of: card.id),
                                targeted: targeted,
                                proximity: nearest?.id == card.id ? nearest?.strength ?? 0 : 0
                            ))
                            .overlay { selectionOverlay(for: card) }
                            .overlay {
                                if undoPreview != nil {
                                    undoHighlight(for: card)
                                }
                            }
                            .rotationEffect(.degrees(departing && !reduceMotion ? -6 : 0))
                            .offset(y: departing && !reduceMotion ? -(cardFrames[card.id]?.maxY ?? 500) - 30 : 0)
                            .opacity(departing ? 0 : 1)
                            // Measure the slot independently of the lift and departure animations.
                            .background {
                                GeometryReader { proxy in
                                    Color.clear.preference(key: CardFrames.self, value: [card.id: proxy.frame(in: .global)])
                                }
                            }
                            .opacity(interaction.selection?.allowed.contains(card.id) == false ? 0.5 : 1)
                            .matchedGeometryEffect(id: card.id, in: gameViewNamespace)
                    }
                }
                .zIndex(departing ? 1 : 0)
            }
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.28), value: gameModel.handCardIDs)
        .overlay {
            if let inspected, let index = cards.firstIndex(where: { $0.id == inspected.id }) {
                PossibilityView(card: inspected, position: index + 1)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, alignment: index < cards.count / 2 ? .trailing : .leading)
                    .allowsHitTesting(false)
            }
        }
        .sensoryFeedback(.selection, trigger: inspected?.id) { _, id in id != nil }
    }

    @ViewBuilder private func undoHighlight(for card: Card) -> some View {
        // Match by identity so cards that merely slide over after a play stay unmarked.
        let current = gameModel.hand.first { $0.id == card.id }
        if current != card {
            if let current, current.notes.count > card.notes.count,
               case .negativeHint = current.notes.last?.hint {
                CardChangeHighlight(negative: true)
                    .accessibilityLabel("Undo removes a negative hint")
            } else {
                CardChangeHighlight()
                    .accessibilityLabel(current == nil ? "Undo restores this card" : "Undo changes this card")
            }
        }
    }

    private func approachingCard(in eligible: [Card.ID]) -> (id: Card.ID, strength: CGFloat)? {
        guard let drag, drag.target == nil, !reduceMotion else { return nil }
        var nearest: (id: Card.ID, distance: CGFloat)?
        for id in eligible {
            guard let frame = cardFrames[id], !frame.isEmpty else { continue }
            // Measure from the edge so approaching a corner feels like approaching a side.
            let dx = max(0, abs(drag.location.x - frame.midX) - frame.width / 2)
            let dy = max(0, abs(drag.location.y - frame.midY) - frame.height / 2)
            let distance = hypot(dx, dy)
            if distance < (nearest?.distance ?? 72) {
                nearest = (id, distance)
            }
        }
        guard let nearest else { return nil }
        let t = 1 - nearest.distance / 72
        return (nearest.id, t * t * (3 - 2 * t))
    }

    @ViewBuilder private func selectionOverlay(for card: Card) -> some View {
        switch interaction {
        case .hinting(let selection):
            let selected = selection.selected.contains(card.id)
            Button {
                selection.toggle(card.id)
            } label: {
                GameStyle.selection(opacity: selected ? 0.14 : 0.04)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .background(Color(.Theme.background), in: Circle())
                            .offset(x: 3, y: -3)
                    }
            }
            .disabled(!selection.allowed.contains(card.id))
            .accessibilityIdentifier("select.\(card.id)")
            .accessibilityLabel("Select card for hint")
            .accessibilityAddTraits(selected ? .isSelected : [])
        case .playing:
            Button {
                guard case .playing = interaction else { return }
                dismissCard(card.id, swiped: false)
            } label: {
                GameStyle.selection(opacity: 0.18)
                    .overlay { Image(systemName: "chevron.up.circle.fill").font(.title) }
            }
            .accessibilityLabel("Play card")
        default:
            EmptyView()
        }
    }

    private func focus(_ card: Card) {
        guard interaction.isIdle, !expanded else { return }
        withAnimation(reduceMotion ? nil : GameStyle.transition) {
            interaction = .editing(card, UUID())
        }
    }

    private func dismissCard(_ id: Card.ID, swiped: Bool) {
        let motion = swiped ? Animation.linear(duration: 0.2) : .easeIn(duration: 0.3)
        let exit = reduceMotion ? Animation.easeOut(duration: 0.14) : motion
        withAnimation(exit, completionCriteria: .removed) {
            interaction = .departing(id)
        } completion: {
            guard interaction.departingCardID == id else { return }
            // Playing also draws the replacement, so keep the original hand until the exit finishes.
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.28)) {
                gameModel.playCard(id: id)
                interaction = .idle
            }
        }
    }

    @ViewBuilder private func optionalCardChopContent(card: Card, previewHand: [Card]?) -> some View {
        if settingsModel.chopSetting.isEnabled {
            ZStack {
                Color.clear

                CardChopContentView(
                    interactor: gameModel,
                    card: card,
                    isDisabled: !interaction.isIdle,
                    tips: expanded || drag != nil || !interaction.isIdle || previewHand != nil ? nil : tips,
                    previewChop: previewHand.map { hand in
                        hand.first { !$0.isChopMoved && !$0.isActive }?.id == card.id
                    }
                )
            }
            .frame(height: 18)
        }
    }

    @ViewBuilder private func optionalCardStartingHandContent(card: Card) -> some View {
        if settingsModel.markStartingHandSetting {
            Text("Starting hand")
                .italic()
                .font(.caption2)
                .foregroundStyle(Color(.Theme.secondaryText))
                .padding(.horizontal, 6)
                .background(Color(.Theme.background), in: Capsule())
                .opacity(gameModel.wasInStartingHand(card) ? 1 : 0)
        }
    }
}

private struct HintLift: ViewModifier {
    let order: Int?
    let targeted: Bool
    let proximity: CGFloat
    @State private var rippleHeight: CGFloat = 0

    func body(content: Content) -> some View {
        let lift: CGFloat = if order == nil {
            0
        } else if targeted {
            12
        } else {
            rippleHeight + (9 - rippleHeight) * proximity
        }

        content
            .offset(y: -lift)
            .animation(.spring(duration: 0.24, bounce: 0.12), value: lift)
            .task(id: order) {
                rippleHeight = 0
                guard let order else { return }
                // Only stagger pickup. Moving the finger must not restart the ripple.
                do {
                    try await Task.sleep(for: .milliseconds(order * 55))
                    rippleHeight = 8
                    try await Task.sleep(for: .milliseconds(180))
                    rippleHeight = 4
                } catch {
                    // A release cancels pending lifts.
                }
            }
    }
}
