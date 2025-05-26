//
//  Card+Comparable.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import Foundation

extension Card.SuiteHintViewModel: Comparable {
    static func < (lhs: Card.SuiteHintViewModel, rhs: Card.SuiteHintViewModel) -> Bool {
        if lhs.isNegativeTip && !rhs.isNegativeTip {
            return true

        }

        if rhs.isNegativeTip && !lhs.isNegativeTip {
            return false
        }

        if lhs.suite != rhs.suite {
            return lhs.suite < rhs.suite
        }

        if (lhs.givenInRound ?? 0) != (rhs.givenInRound ?? 0) {
            return (lhs.givenInRound ?? 0) < (rhs.givenInRound ?? 0)
        }

        return lhs.touchedWhileChop
    }
}

extension Note.Suite: Comparable {
    static func < (lhs: Note.Suite, rhs: Note.Suite) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}


extension Card.RankHintViewModel: Comparable {
    static func < (lhs: Card.RankHintViewModel, rhs: Card.RankHintViewModel) -> Bool {
        if lhs.isNegativeTip && !rhs.isNegativeTip {
            return true

        }

        if rhs.isNegativeTip && !lhs.isNegativeTip {
            return false
        }

        if lhs.rank != rhs.rank {
            return lhs.rank < rhs.rank
        }

        if (lhs.givenInRound ?? 0) != (rhs.givenInRound ?? 0) {
            return (lhs.givenInRound ?? 0) < (rhs.givenInRound ?? 0)
        }

        return lhs.touchedWhileChop
    }
}

extension Note.Rank: Comparable {
    static func < (lhs: Note.Rank, rhs: Note.Rank) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}
