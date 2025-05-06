//
//  FocusedCardView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//

import SwiftUI

struct FocusedCardView: View {
    let gameViewNamespace: Namespace.ID
    let onDismiss: () -> Void

    @Binding var focusCard: Card

    @StateObject private var visibilityViewModel = CardViewVisibilityViewModel()

    var body: some View {
        HStack {
            CardView(card: focusCard)
                .onTapGesture {
                    onDismiss()
                }
                .matchedGeometryEffect(id: focusCard.id, in: gameViewNamespace)
            ScrollView {
                HStack {
                    let remainingPossibilities = focusCard.remainingPossibilities

                    ForEach(Note.Suite.allCases, id: \.self) { suite in
                        let isAvailable = remainingPossibilities.contains { validSuite, validNumber in
                            validSuite == suite
                        }
                        if isAvailable {
                            VStack {
                                ForEach(Note.Number.allCases, id: \.self) { number in
                                    let isAvailable = remainingPossibilities.contains { validSuite, validNumber in
                                        validSuite == suite && validNumber == number
                                    }

                                    if isAvailable {
                                        tipPicker(suite: suite, number: number)
                                    }
                                }
                            }
                        }
                    }
                    Spacer()
                }
                .padding(.trailing, 8)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom) {
                HStack {
//                    Button("If...") {
//
//                    }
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
            .padding(.trailing, -8)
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

    @ViewBuilder private func tipPicker(suite: Note.Suite, number: Note.Number) -> some View {
        Button {
            if focusCard.notes.contains(where: { note in
                if case .implicit(suite, number) = note.hint {
                    true
                } else {
                    false
                }
            }) {
                self.focusCard.notes.removeAll(where: { note in
                    if case .implicit(suite, number) = note.hint {
                        true
                    } else {
                        false
                    }
                })
            } else {
                self.focusCard.notes.append(
                    Note(
                        round: 0,
                        touchedWhileChop: false,
                        hint: .implicit(suite, number)
                    )
                )
            }
        } label: {
            ImplicitNotePickerView(number: number, suite: suite)
                .overlay {
                    let isSelected = focusCard.notes.contains { note in
                        switch note.hint {
                        case .implicit(suite, number):
                            true
                        default:
                            false
                        }
                    }

                    if isSelected {
                        Capsule()
                            .stroke(Color.black)
                            .opacity(visibilityViewModel.opacity)
                    }
                }
        }
        .tint(.black)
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
}

