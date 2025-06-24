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
        .safeAreaInset(edge: .bottom) {
            toolbar
                .padding(.horizontal)
                .padding(.vertical, 4)
                .background(Material.ultraThin.secondary, in: Capsule())
                .frame(maxWidth: .infinity, alignment: .center)
                .animation(.default, value: noteCondition)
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

    @State private var noteModifier: NoteModifier = .simple
    @State private var noteCondition: NoteCondition?

    enum NoteCondition: String, CaseIterable {
        case finesse
        case prompt
        case save
        case play

        var label: String {
            self.rawValue.capitalized
        }
    }

    enum NoteModifier: String, CaseIterable {
        case simple
        case negation

        var label: String {
            self.rawValue.capitalized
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
    }

    @State private var isPresentingRemoveAllConfirmationDialog = false

    @ViewBuilder private var toolbar: some View {
        HStack {
            Button("Close") {
                self.onDismiss()
            }
            .popoverTip(tips.currentTip as? ExitCardFocusTip, arrowEdge: .bottom)
            .buttonStyle(.bordered)

            Picker("Condition", selection: $noteCondition) {
                ForEach(NoteCondition.allCases, id: \.rawValue) {
                    Text($0.label)
                        .tag($0)
                }
                Text("No condition")
                    .tag(NoteCondition?.none)
            }
            .pickerStyle(.menu)
            .fixedSize()

            Picker("", selection: $noteModifier) {
                ForEach(NoteModifier.allCases, id: \.rawValue) {
                    Text($0.label)
                        .tag($0)
                }
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .padding(.horizontal)

            Button("Remove all", systemImage: "trash") {
                isPresentingRemoveAllConfirmationDialog.toggle()
            }
            .buttonStyle(.bordered)
            .confirmationDialog(
                "Remove all notes?",
                isPresented: $isPresentingRemoveAllConfirmationDialog,
                titleVisibility: .visible
            ) {
                Button("Yes", role: .destructive) {
                    self.focusCard.notes.removeAll(where: {
                        switch $0.hint {
                        case .implicit, .negativeImplicit:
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

        if isSuiteAvailable || noteModifier == .negation {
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

        if isAvailable || noteModifier == .negation {
            ImplicitNotePickerView(
                modifier: noteModifier == .negation ? .negative : nil,
                rank: rank,
                suite: suite,
                notes: $focusCard.notes
            )
        }
    }
}

#Preview(traits: .landscapeRight) {
    @State @Previewable var focusCard = Card(id: 0)
    @State @Previewable var settingsModel = SettingsModel.shared

    FocusedCardView(
        gameViewNamespace: Namespace().wrappedValue.self,
        onDismiss: {
        },
        focusCard: $focusCard
    )
    .padding()
    .background(Color.secondary)
    .tint(.black)
    .environment(settingsModel)
    .onAppear {
        settingsModel.tiltSetting = .alwaysVisible
    }
}

