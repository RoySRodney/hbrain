//
//  Note.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import Foundation
import SwiftUI

struct Note: Hashable, Codable {
    enum Suite: Int, CaseIterable, Codable {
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
        case suite(Suite)
        case rank(Rank)

        var description: String {
            switch self {
            case .suite(let suite):
                let suiteString = switch suite {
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
                return "Suite hint: " + suiteString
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
        /// E.g for a fix tip, the card has an active tip but is not touched
        case noTouch
    }
    enum Hint: Hashable, Codable {
        case implicit(Suite, Rank, NoteModifier?, NoteCondition?)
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
    var isSuite: Bool {
        switch self {
        case .suite:
            true
        case .rank:
            false
        }
    }

    var isRank: Bool {
        switch self {
        case .suite:
            false
        case .rank:
            true
        }
    }
}
