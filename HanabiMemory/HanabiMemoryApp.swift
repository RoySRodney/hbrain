//
//  HanabiMemoryApp.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

@main
struct HanabiMemoryApp: App {
    @State private var gameModel = GameModel()

    @State private var isPresentingNewGameMenu = false

    var body: some Scene {
        WindowGroup {
            GameView(
                gameModel: gameModel
            )
            .onAppear {
                gameModel.startGame(handSize: 5)
                UIApplication.shared.isIdleTimerDisabled = true
            }
            .overlay(alignment: .topTrailing) {
                Button("New game") {
                    isPresentingNewGameMenu.toggle()
                }
                .tint(.cyan)
                .padding()
            }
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

