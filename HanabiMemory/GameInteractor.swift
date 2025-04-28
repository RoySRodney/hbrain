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
    func playCard(position: Int)


    /// Marks the cards in a specific hand position with an explicit hint.
    /// This does not advance the round.
    func markExplicitHint(_ hint: Note.ExplicitHint, cardPositions: [Int])

    /// Marks a card in a specific hand position with player assumptions.
    func markImplicitHints(_ hints: [(Note.Suite, Note.Number)], cardPosition: Int)

    func startGame(handSize: Int)
}
