//
//  GameView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI
import TipKit

struct GameView: View {
    @Environment(SettingsModel.self) var settingsModel: SettingsModel

    var gameModel: GameModel

    @Namespace private var gameViewNamespace

    @State private var focusCard: Card? = nil

    @State private var selectingTip: Note.ExplicitHint? = nil
    @State private var selectingCardsForTip: Set<Card.ID> = []

    @State private var selectingCardToPlay = false

    @State private var isPresentingUndoConfirmation = false
    @State private var isPresentingNewGameMenu: Bool

    init(gameModel: GameModel) {
        self.gameModel = gameModel
        _isPresentingNewGameMenu = State(initialValue: gameModel.handCards.isEmpty)
    }

    @State private var tips = TipGroup {
        IntroTip()
        PlayACardTip()
        ChopTip()
    }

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
            if settingsModel.isShowingHistory {
                HistoryView(history: gameModel.gameHistory)
                    .frame(height: 100)
            } else {
                if focusCard == nil {
                    BottomActionBarView(
                        hintInProgress: $selectingTip,
                        focusCard: focusCard,
                        tips: tips
                    ) { action in
                        switch action {
                        case .confirmHint(let hint):
                            gameModel.markExplicitHint(
                                hint,
                                cardIds: selectingCardsForTip,
                                touchCards: isMarkTipModifierEnabled
                            )
                        case .playCard:
                            withAnimation {
                                self.selectingCardToPlay.toggle()
                            }
                        }
                    }
                }
            }
        }
        .opacity(didStartGame ? 1 : 0)
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                if focusCard == nil && selectingTip == nil {
                    if didStartGame {
                        Text("Round \(gameModel.currentRound)")
                            .contentTransition(.numericText())
                            .animation(.default, value: gameModel.currentRound)
                        undoButton
                        showHistoryButton
                        giveTipButton
                    }
                    settingsButton
                    Spacer()

                    if !settingsModel.isShowingHistory {
                        newGameButton
                    }
                } else {
                    noMarkButton
                        .padding(.top)
                        .padding(.leading)
                    Spacer()
                }
            }
            .buttonStyle(.bordered)
            .padding(.horizontal, 12)
            .background(Color(.Theme.background).opacity(0.56), in: Capsule())
            .padding(.vertical, 6)
        }
        .background {
            Image(.Theme.festivalSky)
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation {
                        // Cancel interactions by tapping background
                        focusCard = nil
                        selectingTip = nil
                    }
                }
        }
        .foregroundStyle(Color(.Theme.primaryText))
        .onChange(of: selectingTip) {
            selectingCardsForTip = []
            isMarkTipModifierEnabled = true
        }
        .tint(Color(.Theme.primaryButtonBackground))
        .environment(gameModel)
        .overlay {
            TipView(tips.currentTip as? IntroTip)
        }
    }

    private var didStartGame: Bool {
        !gameModel.handCards.isEmpty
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
        let cards: [Card] = switch settingsModel.cardOrderSetting {
        case .chopRight:
            gameModel.resolvedHandCards.reversed()
        case .chopLeft:
            gameModel.resolvedHandCards
        }

        ForEach(cards, id: \.id) { card in
            VStack(spacing: 5) {
                optionalCardChopContent(card: card)
                optionalCardStartingHandContent(card: card)

                let isPlayable = selectingTip?.isLegalFor(card: card) ?? false

                CardView(card: card)
                    .modifier(SwipeableViewModifier(
                        triggerOnPress: {
                            self.focusCard = card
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
                                    .fill(Color(.Theme.primaryButtonBackground).opacity(0.18))
                                    .overlay {
                                        Image(systemName: "chevron.up.circle.fill")
                                            .font(.title)
                                    }
                            }
                        }
                    }
                    .opacity(selectingTip == nil || isPlayable ? 1 : 0.5)
                    .matchedGeometryEffect(id: card.id, in: gameViewNamespace)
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
                    isDisabled: focusCard != nil || selectingTip != nil,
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
                .fill(Color(.Theme.primaryButtonBackground).opacity(selectingCardsForTip.contains(card.id) ? 0.25 : 0.06))
                .overlay {
                    Image(systemName: selectingCardsForTip.contains(card.id) ? "checkmark.circle.fill" : "circle")
                        .font(.title)
                        .padding(4)
                        .background(Color(.Theme.background), in: Circle())
                }
        }
        .onAppear {
            if isRequired {
                selectingCardsForTip.insert(card.id)
            }
        }
    }

    // MARK: - Buttons

    @ViewBuilder private var undoButton: some View {
        if gameModel.gameHistory.count > 1 {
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

    @State private var isPresentingSettings = false

    @ViewBuilder private var settingsButton: some View {
        Image(systemName: "gear")
            .onTapGesture {
                isPresentingSettings.toggle()
            }
            .sheet(isPresented: $isPresentingSettings) {
                SettingsView()
            }
    }

    @ViewBuilder private var showHistoryButton: some View {
        Button(settingsModel.isShowingHistory ? "Hide history" : "Show history") {
            withAnimation {
                settingsModel.isShowingHistory.toggle()
            }
        }
    }

    @ViewBuilder private var giveTipButton: some View {
        Button("Give tip") {
            gameModel.giveTip()
        }
    }

    @State private var isMarkTipModifierEnabled = true

    @ViewBuilder private var noMarkButton: some View {
        if selectingTip != nil {
            Toggle(
                isMarkTipModifierEnabled ? "Marking touched cards" : "Not marking touched cards",
                isOn: $isMarkTipModifierEnabled
            )
            .toggleStyle(.automatic)
            .fixedSize()
        }
    }

    @State private var isPresentingEndGameToRestartWithCardCount: Int?

    @ViewBuilder private var newGameButton: some View {
        if selectingCardToPlay == false {
            Button("New game") {
                isPresentingNewGameMenu.toggle()
            }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Color(.Theme.buttonText))
            .padding(.vertical, 6)
            .confirmationDialog(
                "Start new game?",
                isPresented: $isPresentingNewGameMenu
            ) {
                Button("4 Cards (4 - 5 players)") {
                    if didStartGame {
                        isPresentingEndGameToRestartWithCardCount = 4
                    } else {
                        withAnimation {
                            gameModel.startGame(handSize: 4)
                        }
                    }
                }
                Button("5 Cards (2 - 3 players)") {
                    if didStartGame {
                        isPresentingEndGameToRestartWithCardCount = 5
                    } else {
                        withAnimation {
                            gameModel.startGame(handSize: 5)
                        }
                    }
                }
            }
            .confirmationDialog(
                "You current game will end and can't be recovered.",
                item: $isPresentingEndGameToRestartWithCardCount) { cardCount in
                    Button("You current game will end and can't be recovered.", role: .destructive) {
                        withAnimation {
                            gameModel.startGame(handSize: cardCount)
                        }
                    }
                }
        }
    }
}

//#Preview(traits: .landscapeLeft) {
//    @State @Previewable var gameModel = GameModel()
//
//    GameView(
//        gameModel: gameModel
//    )
//    .onAppear {
//        gameModel.startGame(handSize: 5)
//    }
//}
