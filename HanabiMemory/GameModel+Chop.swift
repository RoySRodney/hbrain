//
//  GameModel+Chop.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//

import Foundation

extension GameModel {
    func isChop(card: Card) -> Bool {
        isChop(cardId: card.id)
    }

    func isChop(cardId: Card.ID) -> Bool {
        resolvedHandCards.firstIndex { $0.id == cardId } == chopPosition
    }

    var chopPosition: Int? {
        resolvedHandCards.firstIndex {
            $0.notes.allSatisfy {
                switch $0.hint {
                case .implicit, .negativeHint:
                    return true
                case .explicitHint(let explicitHint):
                    return false
                }
            }
        }
    }
}
