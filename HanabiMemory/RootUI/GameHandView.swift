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

    var body: some View {
        let cards: [Card] = switch settingsModel.cardOrderSetting {
        case .chopRight:
            gameModel.hand.reversed()
        case .chopLeft:
            gameModel.hand
        }

        HStack(alignment: .bottom) {
            ForEach(cards) { card in
                VStack(spacing: 5) {
                    optionalCardChopContent(card: card)
                        .opacity(drag == nil ? 1 : 0)
                        .animation(.easeOut(duration: 0.15), value: drag != nil)
                    optionalCardStartingHandContent(card: card)

                    if case .editing(let focused, _) = interaction, focused.id == card.id {
                        // Reserve the slot without registering a second matched geometry source.
                        CardView(card: card).hidden()
                    } else {
                        CardView(card: card)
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
                            .accessibilityAddTraits(.isButton)
                            .accessibilityAction {
                                guard interaction.isIdle else { return }
                                interaction = .editing(card, UUID())
                            }
                            .accessibilityHidden(!interaction.isIdle)
                            .allowsHitTesting(interaction.isIdle)
                            .overlay {
                                if interaction.isIdle && drag?.target == card.id {
                                    GameStyle.selection(opacity: 0.25)
                                        .overlay(GameStyle.cardShape.strokeBorder(.tint, lineWidth: 3))
                                }
                            }
                            .background {
                                GeometryReader { proxy in
                                    Color.clear.preference(key: CardFrames.self, value: [card.id: proxy.frame(in: .global)])
                                }
                            }
                            .overlay { selectionOverlay(for: card) }
                            .opacity(interaction.selection?.allowed.contains(card.id) == false ? 0.5 : 1)
                            .matchedGeometryEffect(id: card.id, in: gameViewNamespace)
                            .modifier(HintBounce(active: !reduceMotion && drag?.selection.allowed.contains(card.id) == true))
                    }
                }
            }
        }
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
                withAnimation(GameStyle.transition) {
                    interaction = .idle
                    gameModel.playCard(id: card.id)
                }
            } label: {
                GameStyle.selection(opacity: 0.18)
                    .overlay { Image(systemName: "chevron.up.circle.fill").font(.title) }
            }
            .accessibilityLabel("Play card")
        default:
            EmptyView()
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

private struct HintBounce: ViewModifier {
    let active: Bool

    func body(content: Content) -> some View {
        content.phaseAnimator(active ? [false, true] : [false]) { view, lifted in
            view.offset(y: active && lifted ? -7 : 0)
        } animation: { lifted in
            lifted ? .easeOut(duration: 0.32) : .spring(duration: 0.45, bounce: 0.4)
        }
    }
}
