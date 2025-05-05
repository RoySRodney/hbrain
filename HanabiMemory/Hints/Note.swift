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
    }

    enum Hint: Hashable, Codable {
        case implicit(Suite, Number)
        case explicitHint(ExplicitHint)
        /// An explicit hint did not apply to this card
        case negativeHint(ExplicitHint)
    }

    /// Round this note was taken
    let round: Round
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
