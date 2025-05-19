//
//  GameModel+startingHand.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import Foundation

extension GameModel {
    func wasInStartingHand(_ card: Card) -> Bool {
        startingHand.contains { $0.id == card.id }
    }

    private var startingHand: [Card] {
        self.gameHistory.first?.cards ?? []
    }
}
