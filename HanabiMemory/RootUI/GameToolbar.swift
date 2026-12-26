import SwiftUI
import TipKit

struct GameToolbar: View {
    @State private var showsHistory = false
    let gameModel: GameModel
    let giveHintTip: GiveHintTip?

    @Binding var isPresentingUndoConfirmation: Bool
    @Binding var isPresentingNewGameMenu: Bool
    @State private var isPresentingSettings = false
    @State private var restartHandSize: Int?

    private var didStartGame: Bool { !gameModel.handCardIDs.isEmpty }

    var body: some View {
        HStack {
            if didStartGame {
                Text(isPresentingUndoConfirmation ? "Undo preview" : "Round \(gameModel.currentRound)")
                    .contentTransition(.numericText())
                    .animation(.default, value: gameModel.currentRound)
                undoButton
                showHistoryButton
                giveHintButton
            }
            settingsButton
            Spacer()
            newGameButton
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
            } message: {
                if let previous = gameModel.gameHistory.dropLast().last {
                    Text("Previewing your hand after undo · Round \(previous.currentRound)")
                }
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
        Button("Show history") { showsHistory = true }
            .fullScreenCover(isPresented: $showsHistory) {
                HistoryView(history: gameModel.gameHistory)
            }
    }

    @ViewBuilder private var giveHintButton: some View {
        Button("Give hint") {
            gameModel.giveHint()
        }
        .popoverTip(giveHintTip, arrowEdge: .top)
    }

    private var newGameButton: some View {
        Button("New game") { isPresentingNewGameMenu = true }
            .buttonStyle(.borderedProminent)
            .foregroundStyle(Color(.Theme.buttonText))
            .padding(.vertical, 6)
            .confirmationDialog("Start new game?", isPresented: $isPresentingNewGameMenu, titleVisibility: .visible) {
                if didStartGame {
                    Button("Continue current game") { isPresentingNewGameMenu = false }
                }
                Button("4 Cards (4 - 5 players)") { chooseHandSize(4) }
                Button("5 Cards (2 - 3 players)") { chooseHandSize(5) }
            } message: {
                if didStartGame {
                    Text("Your current game is on round \(gameModel.currentRound).")
                }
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
