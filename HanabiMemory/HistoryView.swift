//
//  HistoryView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import SwiftUI
import TipKit

struct HistoryView: View {
    var history: GameModel.GameHistory

    private let scrollEndId = "SCROLL_END"

    @State private var historyTip = HistoryTip()

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            ScrollViewReader { proxy in
                HStack {
                    ForEach(history.enumerated(), id: \.offset) { _, snapshot in
                        Text(snapshot.lastAction.description)
                            .padding(8)
                            .background(Color(.Theme.background), in: Capsule())
                    }
                    Color.clear
                        .id(scrollEndId)
                }
                .onAppear {
                    withAnimation(GameStyle.transition) {
                        proxy.scrollTo(scrollEndId, anchor: .trailing)
                    }
                }
            }
        }
        .popoverTip(historyTip)
    }
}

#Preview(traits: .landscapeLeft) {
    @State @Previewable var gameModel = GameModel()

    HistoryView(history: gameModel.gameHistory)
        .frame(maxHeight: 50)
        .frame(maxHeight: .infinity, alignment: .bottom)
        .onAppear {
            gameModel.startGame(handSize: 5)
            gameModel.receiveHint(.rank(.three), cardIDs: [0, 1, 2])
            gameModel.receiveHint(.suit(.blue), cardIDs: [3])
            gameModel.playCard(id: 3)
            gameModel.receiveHint(.rank(.five), cardIDs: [5])
        }
}
