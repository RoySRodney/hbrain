//
//  Card.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import Foundation
import SwiftUI


struct Card: Identifiable {
    /// Historical drawing time
    let id: Int
    var notes: [Note] = []

    /// A card is active if a tip has matched it
    var isActive: Bool {
        notes.contains {
            switch $0.hint {
            case .explicitHint:
                true
            default:
                false
            }
        }
    }
}

extension Card {
    struct NumberHintViewModel: Hashable {
        let round: Round
        let number: Note.Number
        let isNegativeTip: Bool
    }

    var numberTips: [NumberHintViewModel] {
        // Negative number hints are only displayed if there is no explicit hints.
        // ("not 2" is redundant given "is 3")
        // NOTE: implicit tips are displayed elsewhere
        let hasExplicitNumberHint = notes.contains { note in
            if case .explicitHint(.number) = note.hint {
                return true
            }
            return false
        }

        return notes.compactMap { note in
            switch note.hint {
            case let .explicitHint(.number(number)):
                NumberHintViewModel(
                    round: note.round,
                    number: number,
                    isNegativeTip: false
                )
            case let .negativeHint(.number(number)):
                hasExplicitNumberHint ?
                nil : NumberHintViewModel(
                    round: note.round,
                    number: number,
                    isNegativeTip: true
                )
            default:
                nil
            }
        }

    }
}

extension Card {
    struct SuiteHintViewModel: Hashable {
        let suite: Note.Suite
        let isNegativeTip: Bool
    }

    var suiteTips: [SuiteHintViewModel] {
        var tips = notes.compactMap { note in
            switch note.hint {
            case .explicitHint(.suite(let suite)):
                SuiteHintViewModel(
                    suite: suite,
                    isNegativeTip: false
                )
            case .negativeHint(.suite(let suite)):
                SuiteHintViewModel(
                    suite: suite,
                    isNegativeTip: true
                )
            default:
                nil
            }
        }

        var includedSuites = Set<Note.Suite>()
        var excludedSuites = Set<Note.Suite>()

        tips.forEach {
            if $0.isNegativeTip {
                excludedSuites.insert($0.suite)
            } else {
                includedSuites.insert($0.suite)
            }
        }

        if includedSuites.count == 1 && !excludedSuites.isEmpty {
            // Not multi - replace all negative tips with "not multi"
            tips = tips.filter {
                !$0.isNegativeTip
            }
            tips.append(
                SuiteHintViewModel(
                    suite: .multi,
                    isNegativeTip: true
                )
            )

            return tips
        }
        if includedSuites.count > 1 {
            /// Is multi - replace all tips with is multi
            return [
                SuiteHintViewModel(
                    suite: .multi,
                    isNegativeTip: false
                )
            ]
        }


        let remainingOptions = Set(Note.Suite.allCases).subtracting(excludedSuites).subtracting([.multi])
        if remainingOptions.count == 1 {
            // Only one option remains
            return [
                SuiteHintViewModel(
                    suite: remainingOptions.first!,
                    isNegativeTip: false
                )
            ]
        }

        // No special multi handling
        return tips
    }
}

extension Card {
    struct ImplicitHintViewModel: Hashable {
        var suite: Note.Suite
        var number: Note.Number
    }

    var implicitTips: [ImplicitHintViewModel] {
        notes.compactMap { note in
            switch note.hint {
            case let .implicit(suite, number):
                return ImplicitHintViewModel(suite: suite, number: number)
            default:
                return nil
            }
        }
    }
}

