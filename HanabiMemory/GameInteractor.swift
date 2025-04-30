//
//  GameInteractor.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI

protocol GameInteractor {
    /// Advance the game round without any changes to hand
    func giveTip()

    /// Discard or play a card and advance the round.
    /// Remaining cards will fill the missing position, and a new card will be added to the hand.
    /// - Parameter position: card position in hand
    func playCard(id: Card.ID)


    /// Marks cards with an explicit hint.
    /// Other hand cards are marked negatively.
    /// This does not advance the round.
    func markExplicitHint(_ hint: Note.ExplicitHint, cardIds: [Card.ID])

    /// Marks a card in a specific hand position with player assumptions.
    func markImplicitHint(_ hint: (Note.Suite, Note.Number), cardId: Card.ID)

    func unmarkImplicitHint(_ hint: (Note.Suite, Note.Number), cardId: Card.ID)

    func startGame(handSize: Int)
}
