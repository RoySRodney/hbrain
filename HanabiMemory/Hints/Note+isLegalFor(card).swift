//
//  Note+isLegalFor(card).swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//

import Foundation

extension Note.ExplicitHint {
    func isLegalFor(card: Card) -> Bool {
        switch self {
        case .suite(let suite):
            suite.isLegalFor(card: card)
        case .rank(let rank):
            rank.isLegalFor(card: card)
        }
    }
}

private extension Note.Suite {
    func isLegalFor(card: Card) -> Bool {
        for note in card.notes {
            switch note.hint {
            case .negativeHint(.suite(let suite)):
                if suite == self { return false }
            default:
                break
            }
        }

        return true
    }
}

private extension Note.Rank {
    func isLegalFor(card: Card) -> Bool {
        for note in card.notes {
            switch note.hint {
            case .explicitHint(.rank(let rank)):
                if rank != self { return false }
            case .negativeHint(.rank(let rank)):
                if rank == self { return false }
            default:
                break
            }
        }

        return true
    }
}
