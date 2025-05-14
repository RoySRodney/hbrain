//
//  Note+isRequiredFor(card).swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//

import Foundation

extension Note.ExplicitHint {
    func isRequiredFor(card: Card) -> Bool {
        switch self {
        case .suite(let suite):
            suite.isRequiredFor(card: card)
        case .rank(let rank):
            rank.isRequiredFor(card: card)
        }
    }
}

private extension Note.Suite {
    func isRequiredFor(card: Card) -> Bool {
        let suiteTips = Set(
            card.notes.compactMap {
                switch $0.hint {
                case .explicitHint(.suite(let suite)):
                    suite
                default:
                    nil
                }
            }
        )

        let isMultiVariant = true // Explicit change for later lmao

        if isMultiVariant {
            return suiteTips.contains(self) || suiteTips.count > 1
        } else {
            return suiteTips.contains(self)
        }

    }
}

private extension Note.Rank {
    func isRequiredFor(card: Card) -> Bool {
        let rankTips = Set(
            card.rankTips
                .filter {
                    !$0.isNegativeTip
                }
                .map {
                    $0.rank
                }
        )

        return rankTips.contains(self)
    }
}
