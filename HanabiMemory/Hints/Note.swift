//
//  Note.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import Foundation
import SwiftUI

struct Note: Hashable, Codable {
    enum Suit: Int, CaseIterable, Codable {
        case green = 1, blue, yellow, white, red, multi, black

        var canBeHintedDirectly: Bool {
            switch self {
            case .green, .blue, .yellow, .white, .red:
                true
            case .black, .multi:
                false
            }
        }
    }

    enum Rank: Int, CaseIterable, Codable {
        case one = 1, two, three, four, five

        var description: String {
            "\(self.rawValue)"
        }
    }

    enum ExplicitHint: Hashable, Codable {
        case suit(Suit)
        case rank(Rank)

        var description: String {
            switch self {
            case .suit(let suit):
                let suitString = switch suit {
                case .green:
                    "green"
                case .blue:
                    "blue"
                case .yellow:
                    "yellow"
                case .white:
                    "white"
                case .red:
                    "red"
                case .multi:
                    "multi"
                case .black:
                    "black"
                }
                return "Suit hint: " + suitString
            case .rank(let rank):
                let rankString = switch rank {
                case .one:
                    "one"
                case .two:
                    "two"
                case .three:
                    "three"
                case .four:
                    "four"
                case .five:
                    "five"
                }
                return "Rank hint: " + rankString
            }
        }
    }

    enum ExplicitNoteModifier: Codable {
        case touchedWhileChop
        /// E.g for a fix hint, the card has an active hint but is not touched
        case noTouch
    }
    enum Hint: Hashable, Codable {
        case implicit(Suit, Rank, NoteModifier?, NoteCondition?)
        case explicitHint(ExplicitHint)
        /// An explicit hint did not apply to this card
        case negativeHint(ExplicitHint)
    }

    /// Round this note was taken
    let round: Round

    var modifiers: Set<ExplicitNoteModifier> = []

    var touchedWhileChop: Bool {
        self.modifiers.contains(.touchedWhileChop)
    }

    /// Source of note
    let hint: Hint

    var touchesCard: Bool {
        if self.modifiers.contains(.noTouch) {
            return false
        }

        switch self.hint {
        case .implicit, .negativeHint:
            return false
        case .explicitHint:
            return true
        }
    }
}

extension Note.ExplicitHint {
    var isSuit: Bool {
        switch self {
        case .suit:
            true
        case .rank:
            false
        }
    }

    var isRank: Bool {
        switch self {
        case .suit:
            false
        case .rank:
            true
        }
    }
}
