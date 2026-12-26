//
//  BottomActionBarView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 24.12.26.
//

import SwiftUI
import TipKit

struct BottomActionBarView: View {
    @Environment(GameModel.self) private var game
    @Environment(SettingsModel.self) private var settings
    @Binding var interaction: GameInteraction
    let tips: TipGroup
    let cardFrames: [Card.ID: CGRect]
    let dragState: GestureState<HintDrag?>
    let onDrop: (Note.ExplicitHint, CGPoint, Card.ID) -> Void
    private var drag: HintDrag? { dragState.wrappedValue }
    @State private var heldHint: Note.ExplicitHint?

    var body: some View {
        HStack {
            ForEach(Note.Suit.allCases, id: \.self) { suit in
                if suit.canBeHintedDirectly {
                    optionalHintButton(hint: .suit(suit))
                }
            }

            Spacer()

            playCardButton
                .opacity(drag == nil ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: drag != nil)

            Spacer()

            ForEach(Note.Rank.allCases, id: \.self) { rank in
                optionalHintButton(hint: .rank(rank))
            }
        }
        .overlay {
            optionalConfirmButton
        }
        .padding(.vertical, 6)
        .gameToolbarStyle()
        .onChange(of: drag != nil) { _, active in
            guard !active else { return }
            // Keep the hold latched through the toggle's touch-up callback, even on cancellation.
            DispatchQueue.main.async {
                if drag == nil { heldHint = nil }
            }
        }
    }

    @ViewBuilder private func optionalHintButton(hint: Note.ExplicitHint) -> some View {
        if interaction.selection == nil || interaction.selection?.hint == hint {
            let isSelected = Binding(
                get: { interaction.selection?.hint == hint },
                set: { enabled in
                    guard heldHint != hint else { return }
                    if enabled && interaction.isIdle {
                        interaction = .hinting(HintSelection(
                            hint: hint, hand: game.hand, rules: settings.gameRules
                        ))
                    } else if !enabled && interaction.selection?.hint == hint {
                        interaction = .idle
                    }
                }
            )
            Toggle(isOn: isSelected) {
                HintSymbol(hint: hint)
            }
            .accessibilityIdentifier("hint.\(hint.description)")
            .toggleStyle(ButtonToggleStyle())
            .simultaneousGesture(quickHint(hint), isEnabled: interaction.isIdle)
            .opacity(drag == nil ? 1 : 0)
            .animation(.easeOut(duration: 0.15), value: drag != nil)
            .disabled(interaction.isPlaying)
            .opacity(interaction.isPlaying ? 0 : 1)
            .accessibilityHidden(interaction.isPlaying)
        }
    }

    private func quickHint(_ hint: Note.ExplicitHint) -> some Gesture {
        LongPressGesture(minimumDuration: 0.2)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            // Track touch-down while the hold is pending. The sequence initially has no drag sample.
            .simultaneously(with: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .updating(dragState) { phase, state, _ in
                guard case .second(true, let movement)? = phase.first,
                      let location = (movement ?? phase.second)?.location else { return }
                let selection = state?.selection ?? HintSelection(hint: hint, hand: game.hand, rules: settings.gameRules)
                state = HintDrag(selection: selection, location: location, target: target(at: location, for: selection))
            }
            .onChanged { phase in
                if case .second(true, _)? = phase.first { heldHint = hint }
            }
            .onEnded { phase in
                guard interaction.isIdle, case .second(true, let movement?)? = phase.first else { return }
                let selection = HintSelection(hint: hint, hand: game.hand, rules: settings.gameRules)
                guard let id = target(at: movement.location, for: selection) else { return }
                game.receiveHint(hint, cardIDs: selection.required.union([id]))
                onDrop(hint, movement.location, id)
            }
    }

    private func target(at point: CGPoint, for selection: HintSelection) -> Card.ID? {
        cardFrames.first { selection.allowed.contains($0.key) && $0.value.contains(point) }?.key
    }

    @ViewBuilder private var optionalConfirmButton: some View {
        if let selection = interaction.selection {
            Button {
                game.receiveHint(selection.hint, cardIDs: selection.selected, touchCards: selection.marksCards)
                interaction = .idle
            } label: {
                Label("Confirm hint", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 120)
        }
    }

    @ViewBuilder private var playCardButton: some View {
        if interaction.selection == nil {
            Toggle(isOn: Binding(
                get: { interaction.isPlaying },
                set: { playing in
                    guard interaction.isPlaying || interaction.isIdle else { return }
                    interaction = playing ? .playing : .idle
                }
            ).animation(GameStyle.transition)) {
                ViewThatFits {
                    Text("Play Card")
                        .fixedSize(horizontal: true, vertical: false)
                    Image(systemName: "chevron.up.square")
                }
            }
            .toggleStyle(.button)
            .accessibilityLabel("Play Card")
            .popoverTip(tips.currentTip as? PlayACardTip)
        }
    }
}


struct HintSymbol: View {
    let hint: Note.ExplicitHint

    var body: some View {
        switch hint {
        case .rank(let rank):
            Text(rank.description)
                .font(.title)
                .fontWeight(.semibold)
                .frame(width: 30, height: 30)
        case .suit(let suit):
            SuitIcon(suit: suit)
                .frame(width: 30, height: 30)
        }
    }
}
