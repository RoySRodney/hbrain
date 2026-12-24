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
    @State private var isPresentingNewGameMenu = false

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
                    actionBar
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                if focusCard == nil && selectingTip == nil {
                    Text("Round \(gameModel.currentRound)")
                        .contentTransition(.numericText())
                        .animation(.default, value: gameModel.currentRound)
                    undoButton
                    showHistoryButton
                    giveTipButton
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
            .background(Color(.Theme.background).opacity(0.96), in: Capsule())
            .padding(.vertical, 6)
        }
        .background {
            Image(.Theme.festivalSky)
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
        }
        .foregroundStyle(Color(.Theme.primaryText))
        .onChange(of: selectingTip) {
            selectingCardsForTip = []
            isNoMarkTipModifierEnabled = false
        }
        .tint(Color(.Theme.primaryButtonBackground))
        .environment(gameModel)
        .overlay {
            TipView(tips.currentTip as? IntroTip)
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
        let cards: [Card] = switch settingsModel.cardOrderSetting {
        case .chopRight:
            gameModel.resolvedHandCards.reversed()
        case .chopLeft:
            gameModel.resolvedHandCards
        }

        ForEach(cards, id: \.id) { card in
            VStack(spacing: 5) {
                if settingsModel.chopSetting {
                    ZStack {
                        Color.clear
                        cardChopContent(card: card)
                    }
                    .frame(height: 18)
                }

                Text("Starting hand")
                    .italic()
                    .font(.caption2)
                    .foregroundStyle(Color(.Theme.secondaryText))
                    .padding(.horizontal, 6)
                    .background(Color(.Theme.background), in: Capsule())
                    .opacity(settingsModel.markStartingHandSetting && gameModel.wasInStartingHand(card) ? 1 : 0)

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

    @ViewBuilder private func cardChopContent(card: Card) -> some View {
        Group {
            if gameModel.isChop(card: card) {
                Menu("Chop") {
                    Button("Chop Move") {
                        gameModel.setChopMove(for: card, value: true)
                    }
                }
            }

            if card.isChopMoved {
                Menu("Chop Moved") {
                    Button("Undo chop move") {
                        gameModel.setChopMove(for: card, value: false)
                    }
                }
            }
        }
        .font(.caption.bold())
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(Color(.Theme.background), in: Capsule())
        .disabled(focusCard != nil || selectingTip != nil)
        .popoverTip(tips.currentTip as? ChopTip)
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

    @ViewBuilder private var actionBar: some View {
        HStack {
            ForEach(Note.Suite.allCases, id: \.self) { suite in
                if ![.multi, .black].contains(suite)  && (selectingTip == nil || selectingTip == .suite(suite)) {
                    Toggle(
                        isOn: .init(get: {
                            selectingTip == .suite(suite)
                        }, set: { newValue in
                            guard focusCard == nil else {
                                // Prevent tap during animation bug
                                return
                            }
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
                                .background(Color(.Theme.suitPlate), in: Circle())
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
                            guard focusCard == nil else {
                                // Prevent tap during animation bug
                                return
                            }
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
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color(.Theme.background).opacity(0.96), in: Capsule())
        .padding(.vertical, 6)
        .overlay {
            if let selectingTip {
                Button("Confirm tip", systemImage: "checkmark.circle.fill") {
                    gameModel.markExplicitHint(selectingTip, cardIds: selectingCardsForTip, touchCards: !isNoMarkTipModifierEnabled)
                    self.selectingTip = nil
                }
            }
        }
    }

    @ViewBuilder private var playCardButton: some View {
        if focusCard == nil && selectingTip == nil {
                Button {
                    guard focusCard == nil else {
                        // Prevent tap during animation bug
                        return
                    }
                    withAnimation {
                        self.selectingCardToPlay.toggle()
                    }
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

    @State private var isNoMarkTipModifierEnabled = false

    @ViewBuilder private var noMarkButton: some View {
        if selectingTip != nil {
            Toggle(
                "Don't mark cards",
                isOn: $isNoMarkTipModifierEnabled
            )
            .toggleStyle(.button)
        }
    }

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
