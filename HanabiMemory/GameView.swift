//
//  GameView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct GameView: View {
    var gameModel: GameModel

    @Namespace private var gameViewNamespace

    @State private var focusCard: Card? = nil

    @State private var selectingTip: Note.ExplicitHint? = nil
    @State private var selectingCardsForTip: [Card.ID] = []

    @State private var selectingCardToPlay = false

    @State private var isPresentingUndoConfirmation = false

    var body: some View {
        HStack {
            if let focusCard {
                cardFocusContent(focusCard: focusCard)
            } else {
                handContent
            }
        }
        .padding(.horizontal)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if focusCard == nil {
                actionBar
            }
        }
        .overlay(alignment: .topLeading) {
            if !gameModel.gameHistory.isEmpty && focusCard == nil && selectingTip == nil {
                Button("", systemImage: "arrow.uturn.backward.circle") {
                    isPresentingUndoConfirmation = true
                }
                .padding()
                .confirmationDialog(
                    "Undo last tip/played card?",
                    isPresented: $isPresentingUndoConfirmation,
                    titleVisibility: .visible
                ) {
                        Button("👌🏻") {
                            withAnimation {
                                gameModel.undo()
                            }
                        }
                    }
            }
        }
        .background(Color.secondary)
        .onChange(of: selectingTip) {
            selectingCardsForTip = []
        }
        .tint(.black)
    }

    @ViewBuilder private func cardFocusContent(focusCard: Card) -> some View {
        CardView(card: focusCard, onTapNotes: {
            withAnimation {
                self.focusCard = nil
            }
        })
        .matchedGeometryEffect(id: focusCard.id, in: gameViewNamespace)
        Spacer()
        ScrollView {
            HStack {
                let remainingPossibilities = focusCard.remainingPossibilities

                ForEach(Note.Suite.allCases, id: \.self) { suite in
                    VStack {
                        ForEach(Note.Number.allCases, id: \.self) { number in
                            let isAvailable = remainingPossibilities.contains { validSuite, validNumber in
                                validSuite == suite && validNumber == number
                            }

                            Button {
                                if focusCard.notes.contains(where: { note in
                                    if case .implicit(suite, number) = note.hint {
                                        true
                                    } else {
                                        false
                                    }
                                }) {
                                    self.focusCard?.notes.removeAll(where: { note in
                                        if case .implicit(suite, number) = note.hint {
                                            true
                                        } else {
                                            false
                                        }
                                    })
                                    gameModel.unmarkImplicitHint(
                                        (suite, number),
                                        cardId: focusCard.id
                                    )
                                } else {
                                    self.focusCard?.notes.append(
                                        Note(
                                            round: 0,
                                            hint: .implicit(suite, number)
                                        )
                                    )
                                    gameModel.markImplicitHint(
                                        (suite, number),
                                        cardId: focusCard.id
                                    )
                                }
                            } label: {
                                ImplicitNotePickerView(number: number, suite: suite)
                            }
                            .disabled(!isAvailable)
                            .opacity(isAvailable ? 1 : 0.5)
                            .tint(.black)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var handContent: some View {
        ForEach(gameModel.resolvedHandCards.reversed(), id: \.id) { card in
            CardView(card: card) {
                withAnimation {
                    self.focusCard = card
                }
            }
            .overlay {
                if selectingTip != nil {
                    Button {
                        selectingCardsForTip.append(card.id)
                    } label: {
                        RoundedRectangle(cornerRadius: 8)
                            .foregroundStyle(selectingCardsForTip.contains{$0 == card.id} ? Color.cyan : Color.indigo)
                            .opacity(0.9)
                    }
                }

                if selectingCardToPlay {
                    Button {
                        withAnimation {
                            selectingCardToPlay = false
                            gameModel.playCard(id: card.id)
                        }
                    } label: {
                        RoundedRectangle(cornerRadius: 8)
                            .foregroundStyle(selectingCardsForTip.contains{$0 == card.id} ? Color.cyan : Color.indigo)
                            .opacity(0.9)
                    }
                }
            }
            .matchedGeometryEffect(id: card.id, in: gameViewNamespace)
        }
    }

    @ViewBuilder private var actionBar: some View {
        HStack {
            ForEach(Note.Suite.allCases, id: \.self) { suite in
                if suite != .multi && (selectingTip == nil || selectingTip == .suite(suite)) {
                    Toggle(
                        isOn: .init(get: {
                            selectingTip == .suite(suite)
                        }, set: { newValue in
                            if newValue {
                                selectingTip = .suite(suite)
                            } else {
                                selectingTip = nil
                            }
                        })) {
                            suite.icon
                                .resizable()
                                .scaledToFit()
                                .frame(width: 30, height: 30)
                        }
                        .toggleStyle(ButtonToggleStyle())
                }
            }

            Spacer()

            playCardButton

            Spacer()

            ForEach(Note.Number.allCases, id: \.self) { number in
                if selectingTip == nil || selectingTip == .number(number) {
                    Toggle(
                        isOn: .init(get: {
                            selectingTip == .number(number)
                        }, set: { newValue in
                            if newValue {
                                selectingTip = .number(number)
                            } else {
                                selectingTip = nil
                            }
                        })) {
                            Text(number.description)
                                .font(.title)
                                .fontWeight(.semibold)
                                .frame(width: 30, height: 30)
                        }
                        .toggleStyle(ButtonToggleStyle())
                }
            }

            if let selectingTip {
                Button("Confirm tip", systemImage: "checkmark.circle.fill") {
                    gameModel.markExplicitHint(selectingTip, cardIds: selectingCardsForTip)
                    self.selectingTip = nil
                }
            }
        }
        .padding()
    }

    @ViewBuilder private var playCardButton: some View {
        if focusCard == nil && selectingTip == nil {
            Button("Play card") {
                withAnimation {
                    self.selectingCardToPlay.toggle()
                }
            }
        }
    }
}

#Preview(traits: .landscapeLeft) {
    @State @Previewable var gameModel = GameModel()

    GameView(
        gameModel: gameModel
    )
    .onAppear {
        gameModel.startGame(handSize: 5)
    }
}
