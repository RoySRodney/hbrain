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
        let number: Note.Number
        /// This tip was given to a chop :)
        var touchedWhileChop: Bool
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


        let unfilteredTips = notes.compactMap { note in
            switch note.hint {
            case let .explicitHint(.number(number)):
                NumberHintViewModel(
                    number: number,
                    touchedWhileChop: note.touchedWhileChop,
                    isNegativeTip: false
                )
            case let .negativeHint(.number(number)):
                hasExplicitNumberHint ?
                nil : NumberHintViewModel(
                    number: number,
                    touchedWhileChop: false, // negative tips are untouched
                    isNegativeTip: true
                )
            default:
                nil
            }
        }

        return Set(unfilteredTips).sorted()
    }
}

extension Card {
    struct SuiteHintViewModel: Hashable {
        let suite: Note.Suite
        /// This tip was given to a chop :)
        var touchedWhileChop: Bool
        let isNegativeTip: Bool
    }

    var suiteTips: [SuiteHintViewModel] {
        let unfilteredTips = notes.compactMap { note in
            switch note.hint {
            case .explicitHint(.suite(let suite)):
                SuiteHintViewModel(
                    suite: suite,
                    touchedWhileChop: note.touchedWhileChop,
                    isNegativeTip: false
                )
            case .negativeHint(.suite(let suite)):
                SuiteHintViewModel(
                    suite: suite,
                    touchedWhileChop: false,  // negative tips are untouched
                    isNegativeTip: true
                )
            default:
                nil
            }
        }

        var tips = Set(unfilteredTips)
        var includedSuites = Set<Note.Suite>()
        var excludedSuites = Set<Note.Suite>()

        tips.forEach {
            if $0.isNegativeTip {
                excludedSuites.insert($0.suite)
            } else {
                includedSuites.insert($0.suite)
            }
        }

        if includedSuites.count <= 1 && !excludedSuites.isEmpty {
            // Not multi - add negative tips with "not multi"
            tips.insert(
                SuiteHintViewModel(
                    suite: .multi,
                    touchedWhileChop: false, // implicit multi can not be traced to any touch
                    isNegativeTip: true
                )
            )
        }

        if includedSuites.count >= 1 && excludedSuites.isEmpty {
            /// Is multi - add is multi tip
            tips.insert(
                SuiteHintViewModel(
                    suite: .multi,
                    touchedWhileChop: false, // implicit multi can not be traced to any touch
                    isNegativeTip: false
                )
            )
        }

        return tips.sorted()
    }
}

extension Card {
    struct ImplicitHintViewModel: Hashable {
        var suites: [Note.Suite]
        var numbers: [Note.Number]
    }

    var implicitTips: [ImplicitHintViewModel] {
        let remainingPossibilities = remainingPossibilities
        let implicitTips: [(Note.Suite, Note.Number)] = notes.compactMap { note in
            switch note.hint {
            case let .implicit(suite, number):
                if remainingPossibilities.contains(where: { (validSuite, validNumber) in
                    suite == validSuite && number == validNumber
                }) {
                    return (suite, number)
                }
                return nil
            default:
                return nil
            }
        }

        let implicitTipsGroupedBySuite = groupBySuite(implicitTips)
        let implicitTipsGroupedByNumber = groupByNumber(implicitTips)

        if implicitTipsGroupedBySuite.count < implicitTipsGroupedByNumber.count {
            return implicitTipsGroupedBySuite
        } else {
            return implicitTipsGroupedByNumber
        }
    }

    private func groupBySuite(_ tips: [(Note.Suite, Note.Number)]) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedBySuite: [ImplicitHintViewModel] = []

        Note.Suite.allCases.forEach { suite in
            implicitTipsGroupedBySuite.append(
                (
                    .init(
                        suites: [suite],
                        numbers: tips
                            .filter { tipSuite, tipNumber in
                                tipSuite == suite
                            }.map { tipSuite, tipNumber in
                                tipNumber
                            }
                    )
                )
            )
        }

        implicitTipsGroupedBySuite.removeAll { $0.numbers.isEmpty }

        return implicitTipsGroupedBySuite
    }

    private func groupByNumber(_ tips: [(Note.Suite, Note.Number)]) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedByNumber: [ImplicitHintViewModel] = []

        Note.Number.allCases.forEach { number in
            implicitTipsGroupedByNumber.append(
                (
                    .init(
                        suites: tips
                            .filter { tipSuite, tipNumber in
                                tipNumber == number
                            }.map { tipSuite, tipNumber in
                                tipSuite
                            },
                        numbers: [number]
                    )
                )
            )
        }

        implicitTipsGroupedByNumber.removeAll { $0.suites.isEmpty }

        return implicitTipsGroupedByNumber
    }
}

extension Card {
    var remainingPossibilities: [(Note.Suite, Note.Number)] {
        let allPossibilities = Note.Suite.allCases.flatMap { suite in
            Note.Number.allCases.map { number in
                (suite, number)
            }
        }

        var possibilities = allPossibilities

        for tip in numberTips {
            if tip.isNegativeTip {
                possibilities.removeAll { suite, number in
                    number == tip.number
                }
            } else {
                possibilities.removeAll { suite, number in
                    number != tip.number
                }
            }
        }

        for tip in suiteTips {
            if tip.suite == .multi { continue } // multi tips are derived from other tips and should not imply anything else
            if tip.isNegativeTip {
                possibilities.removeAll { suite, number in
                    suite == tip.suite || suite == .multi
                }
            } else {
                possibilities.removeAll { suite, number in
                    suite != tip.suite && suite != .multi
                }
            }
        }

        return possibilities
    }
}

extension Card.SuiteHintViewModel: Comparable {
    static func < (lhs: Card.SuiteHintViewModel, rhs: Card.SuiteHintViewModel) -> Bool {
        if lhs.isNegativeTip && !rhs.isNegativeTip {
                return true

        }

        if rhs.isNegativeTip && !lhs.isNegativeTip {
            return false
        }

        if lhs.suite == rhs.suite {
            return lhs.touchedWhileChop
        }

        return lhs.suite < rhs.suite
    }
}

extension Note.Suite: Comparable {
    static func < (lhs: Note.Suite, rhs: Note.Suite) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}


extension Card.NumberHintViewModel: Comparable {
    static func < (lhs: Card.NumberHintViewModel, rhs: Card.NumberHintViewModel) -> Bool {
        if lhs.isNegativeTip && !rhs.isNegativeTip {
            return true

        }

        if rhs.isNegativeTip && !lhs.isNegativeTip {
            return false
        }

        return lhs.number < rhs.number
    }
}

extension Note.Number: Comparable {
    static func < (lhs: Note.Number, rhs: Note.Number) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}
