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

    var body: some View {
        let cards: [Card] = switch settingsModel.cardOrderSetting {
        case .chopRight:
            gameModel.hand.reversed()
        case .chopLeft:
            gameModel.hand
        }

        let eligible = cards.filter { drag?.selection.allowed.contains($0.id) == true }.map(\.id)

        let nearest = approachingCard(in: eligible)
        let recipients = drag.flatMap { hint in
            hint.target.map { hint.selection.quickHintCards(for: $0) }
        } ?? []

        HStack(alignment: .bottom) {
            ForEach(cards) { card in
                let identity = settingsModel.revealKnownCards
                    ? CardKnowledge(notes: card.notes).identity(using: settingsModel.gameRules)
                    : nil
                let targeted = recipients.contains(card.id)
                let departing = interaction.departingCardID == card.id
                VStack(spacing: 5) {
                    optionalCardChopContent(card: card)
                        .opacity(drag == nil && !departing ? 1 : 0)
                        .animation(.easeOut(duration: 0.15), value: drag != nil)
                    optionalCardStartingHandContent(card: card)
                        .opacity(departing ? 0 : 1)

                    if case .editing(let focused, _) = interaction, focused.id == card.id {
                        // Reserve the slot without registering a second matched geometry source.
                        CardView(card: card).hidden()
                    } else {
                        RevealingCard(card: card, identity: identity, progress: identity == nil ? 0 : 1)
                            .animation(
                                reduceMotion || identity == nil ? nil : .easeInOut(duration: 0.38),
                                value: identity != nil
                            )
                            .modifier(SwipeableViewModifier(
                                triggerOnPress: {
                                    guard interaction.isIdle else { return }
                                    interaction = .editing(card, UUID())
                                },
                                removeViewOnSwipeUp: {
                                    guard interaction.isIdle else { return }
                                    gameModel.playCard(id: card.id)
                                }
                            ))
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("card.\(card.id)")
                            .accessibilityLabel("Card \(card.id + 1)")
                            .accessibilityValue(identity.map { "\($0.suit) \($0.rank.description)" } ?? "")
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction {
                                guard interaction.isIdle else { return }
                                interaction = .editing(card, UUID())
                            }
                            .accessibilityHidden(!interaction.isIdle)
                            .allowsHitTesting(interaction.isIdle)
                            .overlay {
                                GameStyle.selection(opacity: 0.16)
                                    .overlay(GameStyle.cardShape.strokeBorder(.tint, lineWidth: 3))
                                    .shadow(color: Color(.Theme.primaryButtonBackground).opacity(0.65), radius: 6)
                                    .opacity(targeted ? 1 : 0)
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
                GameStyle.selection(opacity: selected ? 0.25 : 0.06)
                    .overlay {
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .font(.title)
                            .padding(4)
                            .background(Color(.Theme.background), in: Circle())
                    }
            }
            .disabled(!selection.allowed.contains(card.id))
            .accessibilityIdentifier("select.\(card.id)")
            .accessibilityLabel("Select card for hint")
            .accessibilityAddTraits(selected ? .isSelected : [])
        case .playing:
            Button {
                playFromButton(card.id)
            } label: {
                GameStyle.selection(opacity: 0.18)
                    .overlay { Image(systemName: "chevron.up.circle.fill").font(.title) }
            }
            .accessibilityLabel("Play card")
        default:
            EmptyView()
        }
    }

    private func playFromButton(_ id: Card.ID) {
        guard case .playing = interaction else { return }
        let exit = reduceMotion ? Animation.easeOut(duration: 0.14) : .easeIn(duration: 0.3)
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

    @ViewBuilder private func optionalCardChopContent(card: Card) -> some View {
        if settingsModel.chopSetting.isEnabled {
            ZStack {
                Color.clear

                CardChopContentView(
                    interactor: gameModel,
                    card: card,
                    isDisabled: !interaction.isIdle,
                    tips: tips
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

private struct RevealingCard: View, Animatable {
    let card: Card
    let identity: CardKnowledge.Identity?
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        // Swap faces edge-on and rotate the front toward the viewer without mirroring it.
        let faceUp = progress >= 0.5
        let angle = (faceUp ? progress - 1 : progress) * 180
        CardView(card: card, identity: faceUp ? identity : nil)
            .compositingGroup()
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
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
