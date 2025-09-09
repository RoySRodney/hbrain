//
//  Card.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import Foundation
import SwiftUI


struct Card: Identifiable, Codable, Hashable {
    /// Historical drawing time
    let id: Int
    var notes: [Note] = []

    var isChopMoved = false
    
    /// A card is active if a tip has matched it
    var isActive: Bool {
        notes.contains {
            $0.touchesCard
        }
    }
}

// MARK: remainingPossibilities

extension Card {
    var remainingPossibilities: [(Note.Suite, Note.Rank)] {
        let allPossibilities = Note.Suite.allCases.flatMap { suite in
            Note.Rank.allCases.map { rank in
                (suite, rank)
            }
        }

        var possibilities = allPossibilities

        for tip in rankTips {
            if tip.isNegativeTip {
                possibilities.removeAll { suite, rank in
                    rank == tip.rank
                }
            } else {
                possibilities.removeAll { suite, rank in
                    rank != tip.rank
                }
            }
        }

        for tip in suiteTips {
            if tip.suite == .multi { continue } // multi tips are derived from other tips and should not imply anything else
            if tip.suite == .black { continue } // black tips are derived from other tips and should not imply anything else
            if tip.isNegativeTip {
                possibilities.removeAll { suite, rank in
                    if suite == .black { return false }
                    if suite == .multi { return true }
                    return suite == tip.suite
                }
            } else {
                possibilities.removeAll { suite, rank in
                    if suite == .black { return true }
                    if suite == .multi { return false }
                    return suite != tip.suite
                }
            }
        }

        return possibilities
    }
}
