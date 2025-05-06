//
//  GameModel.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI
import Combine

typealias Round = Int

@Observable
class GameModel {
    init() {
        TiltObserver.shared
            .$isTiltDisabled
            .receive(on: DispatchQueue.main)
            .sink {
                self.isTiltDisabled = $0
            }
            .store(in: &cancellables)
    }

    private(set) var currentRound: Round = 1
    /// All cards tracked by the game so far
    /// Card's ID corresponds to their index, so never remove from this array lol :)
    private(set) var cards: [Card] = []
    /// Cards held in hand
    var handCards: [Array.Index] = []

    private(set) var gameHistory: [RoundState] = []

    private(set) var lastAction: String = ""

    /// Set-only because observing SoT
    private(set) var isTiltDisabled: Bool = TiltObserver.shared.isTiltDisabled

    @ObservationIgnored
    private var cancellables = Set<AnyCancellable>()

    struct RoundState {
        let currentRound: Round
        let cards: [Card]
        let handCards: [Array.Index]
        let lastAction: String
    }

    private func drawNewCard() {
        self.cards.append(.init(id: cards.count))
        self.handCards.append(cards.count - 1)
    }

    var resolvedHandCards: [Card] {
        handCards.map {
            cards[$0]
        }
    }

    private func saveCurrentRound() {
        self.gameHistory.append(
            RoundState(
                currentRound: currentRound,
                cards: cards,
                handCards: handCards,
                lastAction: lastAction
            )
        )
    }
}


extension GameModel: GameInteractor {
    func startGame(handSize: Int) {
        self.cards = []
        self.currentRound = 1
        self.handCards = []
        self.gameHistory = []

        while handCards.count < handSize {
            drawNewCard()
        }
    }

    func playCard(id: Card.ID) {
        saveCurrentRound()

        let cardPosition = getPositionInHand(of: id)
        handCards.removeAll {  $0 == id }
        drawNewCard()

        currentRound += 1
        lastAction = "Played card in slot \(cardPosition) (from left)"
    }
    
    func markExplicitHint(_ hint: Note.ExplicitHint, cardIds: Set<Card.ID>) {
        saveCurrentRound()

        let chopPositionBeforeIteration = self.chopPosition

        for handCardRef in self.handCards{
            if cardIds.contains(handCardRef) {
                // Touched
                self.cards[handCardRef].notes.append(
                    .init(
                        round: self.currentRound,
                        touchedWhileChop: chopPositionBeforeIteration == self.handCards.firstIndex(of: handCardRef),
                        hint: .explicitHint(hint)
                    )
                )
            } else {
                // Not touched
                self.cards[handCardRef].notes.append(
                    .init(
                        round: self.currentRound,
                        touchedWhileChop: false, // not touched
                        hint: .negativeHint(hint)
                    )
                )
            }
        }

        currentRound += 1

        lastAction = switch cardIds.count {
        case 0: hint.description + " touching no cards."
        case 1: hint.description + " touching card in slot " + cardIds.map {
            "\(getPositionInHand(of: $0))"
        }.joined(separator: ", ") + " (from left)"
        default: hint.description + " touching cards in slots " + cardIds.map {
            "\(getPositionInHand(of: $0))"
        }.joined(separator: ", ") + " (from left)"
        }
    }

    /// Returns position in hand (as slot, from left, as per h-group https://hanabi.github.io/beginner/card-layout)
    private func getPositionInHand(of cardId: Card.ID) -> Int {
        resolvedHandCards.count - (self.resolvedHandCards.firstIndex(where: { $0.id == cardId }) ?? 0)
    }

    func updateCard(card: Card) {
        guard let index = cards.firstIndex(where: { $0.id == card.id}) else {
            return
        }

        if self.cards[index].hashValue == card.hashValue {
            // skip update if nothing happens
            return
        }
        
        saveCurrentRound()
        self.cards[index] = card
        lastAction = "Note for card slot \(getPositionInHand(of: card.id)) (from left)"
    }


    func undo() {
        guard let restoredState = gameHistory.popLast() else {
            return
        }

        self.currentRound = restoredState.currentRound
        self.handCards = restoredState.handCards
        self.cards = restoredState.cards
        self.lastAction = restoredState.lastAction
    }
}
