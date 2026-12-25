//
//  BottomActionBarView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 24.12.26.
//

import SwiftUI
import TipKit

struct BottomActionBarView: View {
    @Binding var hintInProgress: Note.ExplicitHint?
    var focusCard: Card?
    let tips: TipGroup
    let onAction: (Action) -> Void

    enum Action {
        case confirmHint(Note.ExplicitHint)
        case playCard
    }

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
        if [hint, nil].contains(hintInProgress) {
            Toggle(
                isOn: .init(get: {
                    hintInProgress == hint
                }, set: { newValue in
                    guard focusCard == nil else {
                        // Prevent tap during animation bug
                        return
                    }
                    if newValue {
                        hintInProgress = hint
                    } else {
                        hintInProgress = nil
                    }
                })) {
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
        }
    }

    @ViewBuilder private var optionalConfirmButton: some View {
        if let hint = hintInProgress {
            Button {
                onAction(.confirmHint(hint))
                hintInProgress = nil
            } label: {
                Label("Confirm tip", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 120)
        }
    }

    @ViewBuilder private var playCardButton: some View {
        if focusCard == nil && hintInProgress == nil {
            Button {
                guard focusCard == nil else {
                    // Prevent tap during animation bug
                    return
                }
                onAction(.playCard)
            } label: {
                ViewThatFits {
                    Text("Play Card")
                        .fixedSize(horizontal: true, vertical: false)
                    Image(systemName: "chevron.up.square")
                }
            }
            .popoverTip(tips.currentTip as? PlayACardTip)
        }
    }
}
