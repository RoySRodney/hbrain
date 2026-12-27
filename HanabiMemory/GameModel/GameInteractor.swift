//
//  GameInteractor.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI

enum HintFailure: Error {
    case invalidSelection
    case noRank(slot: Int)
    case noSuit(slot: Int)
}

protocol GameInteractor {
    /// Discard or play a card and advance the round.
    /// Remaining cards will fill the missing position, and a new card will be added to the hand.
    /// - Parameter position: card position in hand
    func playCard(id: Card.ID)


    /// Marks cards with an explicit hint.
    /// Optionally record negative hints on the other cards.
    /// This does not advance the round.
    /// Returns a failure without recording a hint if it leaves a card without an identity.
    @discardableResult
    func receiveHint(_ hint: Note.ExplicitHint, cardIDs: Set<Card.ID>, touchCards: Bool, addNegativeHints: Bool,
                     rules: GameRules) -> Result<Void, HintFailure>

    /// Updates the selected card without affecting any others (e.g for implicit hints)
    func updateCard(card: Card)

    /// Give another player a hint - advance the round without doing anything
    func giveHint()

    func startGame(handSize: Int)

    /// Undo last action
    func undo()
}
