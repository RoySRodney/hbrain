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
        case .number(let number):
            number.isLegalFor(card: card)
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

private extension Note.Number {
    func isLegalFor(card: Card) -> Bool {
        var knownRanks = Set<Note.Number>()
        var negativeRanks = Set<Note.Number>()

        for note in card.notes {
            switch note.hint {
            case .explicitHint(.number(let number)):
                if number != self { return false }
            case .negativeHint(.number(let number)):
                if number == self { return false }
            default:
                break
            }
        }

        return true
    }
}
