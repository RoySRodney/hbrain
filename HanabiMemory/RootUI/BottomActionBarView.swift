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

    var body: some View {
        HStack {
            ForEach(Note.Suite.allCases, id: \.self) { suite in
                if suite.canBeHintedDirectly {
                    optionalHintButton(hint: .suite(suite))
                }
            }

            Spacer()

            playCardButton

            Spacer()

            ForEach(Note.Rank.allCases, id: \.self) { rank in
                optionalHintButton(hint: .rank(rank))
            }
        }
        .overlay {
            optionalConfirmButton
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(.Theme.background).opacity(0.56), in: Capsule())
        .padding(.vertical, 6)
    }

    @ViewBuilder private func optionalHintButton(hint: Note.ExplicitHint) -> some View {
        if interaction.selection == nil || interaction.selection?.hint == hint {
            Toggle(isOn: Binding(
                get: { interaction.selection?.hint == hint },
                set: { enabled in
                    if enabled && interaction.isIdle {
                        interaction = .hinting(HintSelection(
                            hint: hint, hand: game.resolvedHandCards, multi: settings.multiSetting
                        ))
                    } else if !enabled && interaction.selection?.hint == hint {
                        interaction = .idle
                    }
                }
            )) {
                switch hint {
                case .rank(let rank):
                    Text(rank.description)
                        .font(.title)
                        .fontWeight(.semibold)
                        .frame(width: 30, height: 30)
                case .suite(let suite):
                    suite.icon
                        .resizable()
                        .scaledToFit()
                        .frame(width: 30, height: 30)
                }
            }
            .toggleStyle(ButtonToggleStyle())
            .disabled(interaction.isPlaying)
            .opacity(interaction.isPlaying ? 0 : 1)
            .accessibilityHidden(interaction.isPlaying)
        }
    }

    @ViewBuilder private var optionalConfirmButton: some View {
        if let selection = interaction.selection {
            Button {
                game.markExplicitHint(selection.hint, cardIds: selection.selected, touchCards: selection.marksCards)
                interaction = .idle
            } label: {
                Label("Confirm tip", systemImage: "checkmark.circle.fill")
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
            ).animation()) {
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
