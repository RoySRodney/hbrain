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
        case green = 1, blue, yellow, white, red, multi
    }

    enum Number: Int, CaseIterable, Codable {
        case one = 1, two, three, four, five

        var description: String {
            "\(self.rawValue)"
        }
    }

    enum ExplicitHint: Hashable, Codable {
        case suite(Suite)
        case number(Number)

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
                }
                return "Suite hint: " + suiteString
            case .number(let number):
                let rankString = switch number {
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

    enum Hint: Hashable, Codable {
        case implicit(Suite, Number)
        case explicitHint(ExplicitHint)
        /// An explicit hint did not apply to this card
        case negativeHint(ExplicitHint)
    }

    /// Round this note was taken
    let round: Round
    /// This tip was given to a chop :)
    let touchedWhileChop: Bool
    /// Source of note
    let hint: Hint
}

extension Note.ExplicitHint {
    var isSuite: Bool {
        switch self {
        case .suite:
            true
        case .number:
            false
        }
    }

    var isNumber: Bool {
        switch self {
        case .suite:
            false
        case .number:
            true
        }
    }
}
