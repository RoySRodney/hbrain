//
//  GameInteractor.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI

protocol GameInteractor {
    /// Discard or play a card and advance the round.
    /// Remaining cards will fill the missing position, and a new card will be added to the hand.
    /// - Parameter position: card position in hand
    func playCard(id: Card.ID)


    /// Marks cards with an explicit hint.
    /// Other hand cards are marked negatively.
    /// This does not advance the round.
    func markExplicitHint(_ hint: Note.ExplicitHint, cardIds: Set<Card.ID>, touchCards: Bool)

    /// Updates the selected card without affecting any others (e.g for implicit hints)
    func updateCard(card: Card)

    /// Give another player a tip - advance the round without doing anything
    func giveTip()

    func startGame(handSize: Int)

    /// Undo last action
    func undo()
}
