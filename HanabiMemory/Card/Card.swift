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

// MARK: - Rank Hints

extension Card {
    struct RankHintViewModel: Hashable {
        let rank: Note.Rank
        /// This tip was given to a chop :)
        var touchedWhileChop: Bool
        let isNegativeTip: Bool
    }

    var rankTips: [RankHintViewModel] {
        // Negative rank hints are only displayed if there is no explicit hints.
        // ("not 2" is redundant given "is 3")
        // NOTE: implicit tips are displayed elsewhere
        let hasExplicitRankHint = notes.contains { note in
            if case .explicitHint(.rank) = note.hint {
                return true
            }
            return false
        }


        let unfilteredTips = notes.compactMap { note in
            switch note.hint {
            case let .explicitHint(.rank(rank)):
                RankHintViewModel(
                    rank: rank,
                    touchedWhileChop: note.touchedWhileChop,
                    isNegativeTip: false
                )
            case let .negativeHint(.rank(rank)):
                hasExplicitRankHint ?
                nil : RankHintViewModel(
                    rank: rank,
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

// MARK: - Suite Hints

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

// MARK: Implicit Hints

extension Card {
    struct ImplicitHintViewModel: Hashable {
        var suites: [Note.Suite]
        var ranks: [Note.Rank]
    }

    var implicitTips: [ImplicitHintViewModel] {
        let remainingPossibilities = remainingPossibilities
        let implicitTips: [(Note.Suite, Note.Rank)] = notes.compactMap { note in
            switch note.hint {
            case let .implicit(suite, rank):
                if remainingPossibilities.contains(where: { (validSuite, validRank) in
                    suite == validSuite && rank == validRank
                }) {
                    return (suite, rank)
                }
                return nil
            default:
                return nil
            }
        }

        let implicitTipsGroupedBySuite = groupBySuite(implicitTips)
        let implicitTipsGroupedByRank = groupByRank(implicitTips)

        if implicitTipsGroupedBySuite.count < implicitTipsGroupedByRank.count {
            return implicitTipsGroupedBySuite
        } else {
            return implicitTipsGroupedByRank
        }
    }

    private func groupBySuite(_ tips: [(Note.Suite, Note.Rank)]) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedBySuite: [ImplicitHintViewModel] = []

        Note.Suite.allCases.forEach { suite in
            implicitTipsGroupedBySuite.append(
                (
                    .init(
                        suites: [suite],
                        ranks: tips
                            .filter { tipSuite, tipRank in
                                tipSuite == suite
                            }.map { tipSuite, tipRank in
                                tipRank
                            }
                    )
                )
            )
        }

        implicitTipsGroupedBySuite.removeAll { $0.ranks.isEmpty }

        return implicitTipsGroupedBySuite
    }

    private func groupByRank(_ tips: [(Note.Suite, Note.Rank)]) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedByRank: [ImplicitHintViewModel] = []

        Note.Rank.allCases.forEach { rank in
            implicitTipsGroupedByRank.append(
                (
                    .init(
                        suites: tips
                            .filter { tipSuite, tipRank in
                                tipRank == rank
                            }.map { tipSuite, tipRank in
                                tipSuite
                            },
                        ranks: [rank]
                    )
                )
            )
        }

        implicitTipsGroupedByRank.removeAll { $0.suites.isEmpty }

        return implicitTipsGroupedByRank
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
            if tip.isNegativeTip {
                possibilities.removeAll { suite, rank in
                    suite == tip.suite || suite == .multi
                }
            } else {
                possibilities.removeAll { suite, rank in
                    suite != tip.suite && suite != .multi
                }
            }
        }

        return possibilities
    }
}

// MARK: Sorting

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


extension Card.RankHintViewModel: Comparable {
    static func < (lhs: Card.RankHintViewModel, rhs: Card.RankHintViewModel) -> Bool {
        if lhs.isNegativeTip && !rhs.isNegativeTip {
            return true

        }

        if rhs.isNegativeTip && !lhs.isNegativeTip {
            return false
        }

        if lhs.rank == rhs.rank {
            return lhs.touchedWhileChop
        }

        return lhs.rank < rhs.rank
    }
}

extension Note.Rank: Comparable {
    static func < (lhs: Note.Rank, rhs: Note.Rank) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}
