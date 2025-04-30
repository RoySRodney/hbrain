//
//  GameModel.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI

typealias Round = Int

@Observable
class GameModel {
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

    var resolvedHandCards: [Card] {
        handCards.map {
            cards[$0]
        }
    }
}


extension GameModel: GameInteractor {
    func startGame(handSize: Int) {
        self.cards = []
        self.currentRound = 1
        self.handCards = []
        
        while handCards.count < handSize {
            drawNewCard()
        }
    }

    func giveTip() {
        self.currentRound += 1
    }
    
    func playCard(id: Card.ID) {
        handCards.removeAll {  $0 == id }
        drawNewCard()
        self.currentRound += 1
    }
    
    func markExplicitHint(_ hint: Note.ExplicitHint, cardIds: [Card.ID]) {
        for handCardRef in self.handCards{
            if cardIds.contains(handCardRef) {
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
    
    func markImplicitHint(_ hint: (Note.Suite, Note.Number), cardId: Card.ID) {
        self.cards[cardId].notes.append(
            .init(
                round: self.currentRound,
                hint: .implicit(hint.0, hint.1)
            )
        )

    }

    func unmarkImplicitHint(_ hint: (Note.Suite, Note.Number), cardId: Card.ID) {
        self.cards[cardId].notes.removeAll { note in
            if case .implicit(hint.0, hint.1) = note.hint {
                true
            } else {
                false
            }
        }
    }
}
