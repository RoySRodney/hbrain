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
    @State private var selectingCardsForTip: Set<Card.ID> = []

    @State private var selectingCardToPlay = false

    @State private var isPresentingUndoConfirmation = false
    @State private var isPresentingNewGameMenu = false

    var body: some View {
        HStack(alignment: .bottom) {
            if let focusCard {
                cardFocusContent(focusCard: focusCard)
                    .padding(.vertical)
            } else {
                handContent
            }
        }
        .padding(.horizontal)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isPresentingHistory {
                HistoryView(history: gameModel.gameHistory)
                    .frame(height: 100)
            } else {
                if focusCard == nil {
                    actionBar
                }
            }
        }
        .overlay(alignment: .topLeading) {
            HStack {
                undoButton
                showHistoryButton
                opacityToggle
            }
            .buttonStyle(.bordered)
            .padding()
        }
        .background(Color.secondary)
        .onChange(of: selectingTip) {
            selectingCardsForTip = []
        }
        .tint(.black)
        .overlay(alignment: .topTrailing) {
            newGameButton
        }
    }

    // MARK: - Cards

    @ViewBuilder private func cardFocusContent(focusCard: Card) -> some View {
        FocusedCardView(
            gameViewNamespace: gameViewNamespace,
            onDismiss: {
                withAnimation {
                    if let focusCard = self.focusCard {
                        gameModel.updateCard(card: focusCard)
                    }
                    self.focusCard = nil
                }
            },
            focusCard: .init(
                get: {
                    focusCard
                },
                set: { card in
                    self.focusCard = card
                }
            )
        )
    }

    @ViewBuilder private var handContent: some View {
        ForEach(gameModel.resolvedHandCards.reversed(), id: \.id) { card in
            VStack {
                if gameModel.isChop(card: card) {
                    Text("Chop")
                        .italic()
                }
                if gameModel.wasInStartingHand(card) {
                    Text("Starting hand")
                        .italic()
                        .font(.caption2)
                }

                let isPlayable = selectingTip?.isLegalFor(card: card) ?? false

                CardView(card: card)
                    .modifier(SwipeableViewModifier(
                        triggerOnPress: {
                            withAnimation {
                                self.focusCard = card
                            }
                        },
                        removeViewOnSwipeUp: {
                            withAnimation {
                                gameModel.playCard(id: card.id)
                            }
                        })
                    )
                    .overlay {
                        if selectingTip != nil {
                            selectingTipOverlay(card: card)
                                .disabled(!isPlayable)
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
                    .opacity(selectingTip == nil || isPlayable ? 1 : 0.5)
                    .matchedGeometryEffect(id: card.id, in: gameViewNamespace)
            }
        }
    }

    @ViewBuilder private func selectingTipOverlay(card: Card) -> some View {
        let isRequired = selectingTip?.isRequiredFor(card: card) ?? false

        Button {
            if selectingCardsForTip.contains(card.id) {
                if !isRequired {
                    selectingCardsForTip.remove(card.id)
                }
            } else {
                selectingCardsForTip.insert(card.id)
            }
        } label: {
            RoundedRectangle(cornerRadius: 8)
                .foregroundStyle(selectingCardsForTip.contains{$0 == card.id} ? Color.cyan : Color.indigo)
                .opacity(0.9)
        }
        .onAppear {
            if isRequired {
                selectingCardsForTip.insert(card.id)
            }
        }
    }

    // MARK: - Buttons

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

            ForEach(Note.Rank.allCases, id: \.self) { rank in
                if selectingTip == nil || selectingTip == .rank(rank) {
                    Toggle(
                        isOn: .init(get: {
                            selectingTip == .rank(rank)
                        }, set: { newValue in
                            if newValue {
                                selectingTip = .rank(rank)
                            } else {
                                selectingTip = nil
                            }
                        })) {
                            Text(rank.description)
                                .font(.title)
                                .fontWeight(.semibold)
                                .frame(width: 30, height: 30)
                        }
                        .toggleStyle(ButtonToggleStyle())
                }
            }
        }
        .padding()
        .overlay {
            if let selectingTip {
                Button("Confirm tip", systemImage: "checkmark.circle.fill") {
                    gameModel.markExplicitHint(selectingTip, cardIds: selectingCardsForTip)
                    self.selectingTip = nil
                }
            }
        }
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

    @ViewBuilder private var undoButton: some View {
        if gameModel.gameHistory.count > 1 && focusCard == nil && selectingTip == nil {
            Button("Undo", systemImage: "arrow.uturn.backward.circle") {
                isPresentingUndoConfirmation = true
            }
            .confirmationDialog(
                gameModel.gameHistory.last?.lastAction ?? "",
                isPresented: $isPresentingUndoConfirmation,
                titleVisibility: .visible
            ) {
                Button("Undo") {
                    withAnimation {
                        gameModel.undo()
                    }
                }
            }
        }
    }

    @Environment(SettingsModel.self) var settingsModel: SettingsModel

    @ViewBuilder private var opacityToggle: some View {
        @Bindable var settingsModel = settingsModel

        if focusCard == nil && selectingTip == nil {
            Picker(selection: $settingsModel.tiltSetting) {
                ForEach(TiltSetting.allCases, id: \.self) {
                    Label($0.title, systemImage: $0.systemImageName)
                }
            } label: {
                Label(
                    settingsModel.tiltSetting.title,
                    systemImage: settingsModel.tiltSetting.systemImageName
                )
            }
        }
    }

    @State private var isPresentingHistory = false

    @ViewBuilder private var showHistoryButton: some View {
        if focusCard == nil && selectingTip == nil {
            Button("Show history") {
                withAnimation {
                    isPresentingHistory.toggle()
                }
            }
        }
    }

    @ViewBuilder private var newGameButton: some View {
        if focusCard == nil, selectingTip == nil, selectingCardToPlay == false {
            Button("New game") {
                isPresentingNewGameMenu.toggle()
            }
            .tint(.cyan)
            .padding()
            .confirmationDialog(
                "Start new game?",
                isPresented: $isPresentingNewGameMenu) {
                    Button("4 Cards") {
                        withAnimation {
                            gameModel.startGame(handSize: 4)
                        }
                    }
                    Button("5 Cards") {
                        withAnimation {
                            gameModel.startGame(handSize: 5)
                        }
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
