import SwiftUI

struct GameToolbar: View {
    @Environment(SettingsModel.self) private var settingsModel
    let gameModel: GameModel

    @State private var isPresentingUndoConfirmation = false
    @State private var isPresentingNewGameMenu: Bool
    @State private var isPresentingSettings = false
    @State private var restartHandSize: Int?

    init(gameModel: GameModel) {
        self.gameModel = gameModel
        _isPresentingNewGameMenu = State(initialValue: gameModel.handCardIDs.isEmpty)
    }

    private var didStartGame: Bool { !gameModel.handCardIDs.isEmpty }

    var body: some View {
        HStack {
            if didStartGame {
                Text("Round \(gameModel.currentRound)")
                    .contentTransition(.numericText())
                    .animation(.default, value: gameModel.currentRound)
                undoButton
                showHistoryButton
                giveHintButton
            }
            settingsButton
            Spacer()
            if !didStartGame || !settingsModel.isShowingHistory {
                newGameButton
            }
        }
        .buttonStyle(.bordered)
    }

    @ViewBuilder private var undoButton: some View {
        if gameModel.gameHistory.count > 1 {
            Button("Undo", systemImage: "arrow.uturn.backward.circle") {
                isPresentingUndoConfirmation = true
            }
            .confirmationDialog(
                gameModel.gameHistory.last?.lastAction.description ?? "",
                isPresented: $isPresentingUndoConfirmation,
                titleVisibility: .visible
            ) {
                Button("Undo") {
                    withAnimation(GameStyle.transition) {
                        gameModel.undo()
                    }
                }
                .accessibilityIdentifier("confirmUndo")
            }
        }
    }

    @ViewBuilder private var settingsButton: some View {
        Button("Settings", systemImage: "gear") { isPresentingSettings = true }
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .sheet(isPresented: $isPresentingSettings) {
                SettingsView()
            }
    }

    @ViewBuilder private var showHistoryButton: some View {
        Button(settingsModel.isShowingHistory ? "Hide history" : "Show history") {
            withAnimation(GameStyle.transition) {
                settingsModel.isShowingHistory.toggle()
            }
        }
    }

    @ViewBuilder private var giveHintButton: some View {
        Button("Give hint") {
            gameModel.giveHint()
        }
    }

    private var newGameButton: some View {
        Button("New game") { isPresentingNewGameMenu = true }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Color(.Theme.buttonText))
            .padding(.vertical, 6)
            .confirmationDialog("Start new game?", isPresented: $isPresentingNewGameMenu) {
                Button("4 Cards (4 - 5 players)") { chooseHandSize(4) }
                Button("5 Cards (2 - 3 players)") { chooseHandSize(5) }
            }
            .confirmationDialog(
                "Your current game will end and can’t be recovered.",
                item: $restartHandSize,
                titleVisibility: .visible
            ) { size in
                Button("Start new game", role: .destructive) {
                    withAnimation(GameStyle.transition) { gameModel.startGame(handSize: size) }
                }
            }
    }

    private func chooseHandSize(_ size: Int) {
        if didStartGame {
            restartHandSize = size
        } else {
            withAnimation(GameStyle.transition) { gameModel.startGame(handSize: size) }
        }
    }
}
