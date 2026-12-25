//
//  Card+Comparable.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import Foundation

extension Card.SuitHintViewModel: Comparable {
    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.sortKey < rhs.sortKey
    }

    private var sortKey: (Int, Note.Suit, Round, Int) {
        (isNegativeHint ? 0 : 1, suit, givenInRound ?? 0, touchedWhileChop ? 0 : 1)
    }
}

extension Card.RankHintViewModel: Comparable {
    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.sortKey < rhs.sortKey
    }

    private var sortKey: (Int, Note.Rank, Round, Int) {
        (isNegativeHint ? 0 : 1, rank, givenInRound ?? 0, touchedWhileChop ? 0 : 1)
    }
}

extension Note.Suit: Comparable {
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

extension Note.Rank: Comparable {
    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}
