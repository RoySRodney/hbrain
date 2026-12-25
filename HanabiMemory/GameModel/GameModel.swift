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
    private let saveURL: URL?

    init(saveURL: URL? = nil) {
        self.saveURL = saveURL
        guard let saveURL, FileManager.default.fileExists(atPath: saveURL.path) else { return }

        do {
            let history = try JSONDecoder().decode(GameHistory.self, from: Data(contentsOf: saveURL))
            guard let latest = history.last, history.allSatisfy({ state in
                state.cards.indices.allSatisfy { state.cards[$0].id == $0 } &&
                state.handCards.allSatisfy { state.cards.indices.contains($0) }
            }) else { return }

            gameHistory = history
            restore(latest)
        } catch {
            print("Could not load game: \(error)")
        }
    }

    private func restore(_ state: RoundState) {
        currentRound = state.currentRound
        cards = state.cards
        handCards = state.handCards
    }

    private func persistHistory() {
        guard let saveURL else { return }
        do {
            try FileManager.default.createDirectory(
                at: saveURL.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            try JSONEncoder().encode(gameHistory).write(to: saveURL, options: .atomic)
        } catch {
            print("Could not save game: \(error)")
        }
    }

    private(set) var currentRound: Round = 1
    /// All cards tracked by the game so far
    /// Card's ID corresponds to their index, so never remove from this array lol :)
    private(set) var cards: [Card] = []
    /// Cards held in hand
    var handCards: [Array.Index] = []


    private(set) var gameHistory: GameHistory = []

    typealias GameHistory = [RoundState]
    struct RoundState: Hashable, Codable {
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

    private func saveCurrentRound(lastAction: String) {
        self.gameHistory.append(
            RoundState(
                currentRound: currentRound,
                cards: cards,
                handCards: handCards,
                lastAction: lastAction
            )
        )
        persistHistory()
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

        saveCurrentRound(lastAction: "Started game.")
    }

    func playCard(id: Card.ID) {
        let cardPosition = getPositionInHand(of: id)
        handCards.removeAll {  $0 == id }
        drawNewCard()

        currentRound += 1

        saveCurrentRound(lastAction: "Played card in slot \(cardPosition) (from left)")
    }
    
    func markExplicitHint(_ hint: Note.ExplicitHint, cardIds: Set<Card.ID>, touchCards: Bool = true) {
        let chopPositionBeforeIteration = self.chopPosition

        for handCardRef in self.handCards{
            if cardIds.contains(handCardRef) {
                var note = Note(
                    round: self.currentRound,
                    hint: .explicitHint(hint)
                )

                if !touchCards {
                    note.modifiers.insert(.noTouch)
                }

                if chopPositionBeforeIteration == self.handCards.firstIndex(of: handCardRef) {
                    note.modifiers.insert(.touchedWhileChop)
                }

                // Touched
                self.cards[handCardRef].notes.append(
                    note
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

        let lastAction = switch cardIds.count {
        case 0: hint.description + " touching no cards."
        case 1: hint.description + " touching card in slot " + cardIds.map {
            "\(getPositionInHand(of: $0))"
        }.joined(separator: ", ") + " (from left)"
        default: hint.description + " touching cards in slots " + cardIds.map {
            "\(getPositionInHand(of: $0))"
        }.joined(separator: ", ") + " (from left)"
        }

        saveCurrentRound(lastAction: lastAction)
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

        self.cards[index] = card

        saveCurrentRound(lastAction: "Note for card slot \(getPositionInHand(of: card.id)) (from left)")
    }


    func undo() {
        guard gameHistory.count > 1 else { return }
        gameHistory.removeLast()
        if let previous = gameHistory.last {
            restore(previous)
            persistHistory()
        }
    }

    func giveTip() {
        self.currentRound += 1
        self.saveCurrentRound(lastAction: "Gave tip")
    }
}

// MARK: - Chop

extension GameModel {
    func isChop(card: Card) -> Bool {
        isChop(cardId: card.id)
    }

    func isChop(cardId: Card.ID) -> Bool {
        resolvedHandCards.firstIndex { $0.id == cardId } == chopPosition
    }

    var chopPosition: Int? {
        resolvedHandCards.firstIndex {
            !$0.isChopMoved &&
            $0.notes.allSatisfy {
                !$0.touchesCard
            }
        }
    }

    func setChopMove(for card: Card, value: Bool) {
        if let index = cards.firstIndex(of: card) {
            self.cards[index].isChopMoved = value
        }

        let actionDescription = value ? "Chop moved" : "Undid chop move"
        saveCurrentRound(lastAction: "\(actionDescription) card slot \(getPositionInHand(of: card.id)) (from left)")
    }
}
