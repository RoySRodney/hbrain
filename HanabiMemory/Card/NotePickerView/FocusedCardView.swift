//
//  FocusedCardView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//

import SwiftUI
import TipKit

struct FocusedCardView: View {
    @Environment(SettingsModel.self) var settingsModel: SettingsModel

    let gameViewNamespace: Namespace.ID
    let onDismiss: () -> Void

    @Binding var focusCard: Card

    @StateObject private var visibilityViewModel = CardViewVisibilityViewModel()

    @State private var tips = TipGroup {
        CardFocusTip()
        ExitCardFocusTip()
    }

    var body: some View {
        HStack {
            notesSelection
                .padding(.trailing, 8)

            CardView(card: focusCard)
                .onTapGesture {
                    onDismiss()
                }
                .matchedGeometryEffect(id: focusCard.id, in: gameViewNamespace)
                .popoverTip(tips.currentTip as? CardFocusTip, arrowEdge: .leading)
        }
        .background {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    onDismiss()
                }
        }
    }

    @ViewBuilder private var notesSelection: some View {
        ScrollView {
            HStack {
                ForEach(Note.Suite.allCases, id: \.self) {
                    if $0 != .multi || settingsModel.multiSetting {
                        suiteColumn($0)
                    }
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
        .scrollClipDisabled()
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button("Close") {
                    self.onDismiss()
                }
                .popoverTip(tips.currentTip as? ExitCardFocusTip, arrowEdge: .bottom)
                Spacer()
                Button("Remove all", systemImage: "trash") {
                    self.focusCard.notes.removeAll(where: {
                        switch $0.hint {
                        case .implicit:
                            true
                        default:
                            false
                        }
                    })
                }
            }
        }
    }

    @ViewBuilder private func suiteColumn(_ suite: Note.Suite) -> some View {
        let isSuiteAvailable = focusCard.remainingPossibilities
            .contains { validSuite, validRank in
                validSuite == suite
            }

        if isSuiteAvailable {
            VStack {
                ForEach(Note.Rank.allCases, id: \.self) {
                    noteSelectionItem(suite, $0)
                }
            }
        }
    }

    @ViewBuilder private func noteSelectionItem(_ suite: Note.Suite, _ rank: Note.Rank) -> some View {

        let isAvailable = focusCard.remainingPossibilities
            .contains { validSuite, validRank in
                validSuite == suite && validRank == rank
            }

        if isAvailable {
            ImplicitNotePickerView(
                rank: rank,
                suite: suite,
                notes: $focusCard.notes
            )
        }
    }
}

#Preview(traits: .landscapeRight) {
    @State @Previewable var focusCard = Card(id: 0)

    FocusedCardView(
        gameViewNamespace: Namespace().wrappedValue.self,
        onDismiss: {
        },
        focusCard: $focusCard
    )
    .padding()
    .background(Color.secondary)
    .tint(.black)
}

