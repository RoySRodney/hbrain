//
//  GameModel.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI

typealias Round = Int

class GameModel: Observable {
    var currentRound: Round = 1
    /// All cards tracked by the game so far
    /// Card's ID corresponds to their index, so never remove from this array lol :)
    private(set) var cards: [Card] = []
    /// Cards held in hand
    var handCards: [Array.Index] = []


    private func drawNewCard() {
        self.cards.append(.init(id: cards.count))
        self.handCards.append(cards.count - 1)
    }
}


extension GameModel: GameInteractor {
    func startGame(handSize: Int) {
        self.cards = []
        while handCards.count < handSize {
            drawNewCard()
        }
    }

    func giveTip() {
        self.currentRound += 1
    }
    
    func playCard(position: Int) {
        handCards.remove(at: position)
        drawNewCard()
        self.currentRound += 1
    }
    
    func markExplicitHint(_ hint: Note.ExplicitHint, cardPositions: [Int]) {
        for (index, handCardRef) in self.handCards.enumerated() {
            if cardPositions.contains(index) {
                // Touched
                self.cards[handCardRef].notes.append(
                    .init(
                        round: self.currentRound,
                        hint: .explicitHint(hint)
                    )
                )
            } else {
                // Not touched
                self.cards[handCardRef].notes.append(
                    .init(
                        round: self.currentRound,
                        hint: .negativeHint(hint)
                    )
                )
            }
        }
    }
    
    func markImplicitHints(_ hints: [(Note.Suite, Note.Number)], cardPosition: Int) {
        let handCardRef = self.handCards[cardPosition]
        for hint in hints {
            self.cards[handCardRef].notes.append(
                .init(
                    round: self.currentRound,
                    hint: .implicit(hint.0, hint.1)
                )
            )
        }
    }
}
