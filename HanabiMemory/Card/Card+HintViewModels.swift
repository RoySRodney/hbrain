//
//  Card+HintViewModels.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import Foundation


// MARK: - Rank Hints

extension Card {
    struct RankHintViewModel: Hashable {
        let rank: Note.Rank
        /// This tip was given to a chop :)
        var touchedWhileChop: Bool
        let isNegativeTip: Bool
        let givenInRound: Round?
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
                    touchedWhileChop: SettingsModel.shared.chopSetting ? note.touchedWhileChop : false, // if chop is off, treat all hints as not chop
                    isNegativeTip: false,
                    givenInRound: SettingsModel.shared.isShowingHistory ? note.round : nil
                )
            case let .negativeHint(.rank(rank)):
                hasExplicitRankHint ?
                nil : RankHintViewModel(
                    rank: rank,
                    touchedWhileChop: false, // negative tips are untouched
                    isNegativeTip: true,
                    givenInRound: SettingsModel.shared.isShowingHistory ? note.round : nil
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
        let givenInRound: Round?
    }

    var suiteTips: [SuiteHintViewModel] {
        let unfilteredTips = notes.compactMap { note in
            switch note.hint {
            case .explicitHint(.suite(let suite)):
                SuiteHintViewModel(
                    suite: suite,
                    touchedWhileChop: SettingsModel.shared.chopSetting ? note.touchedWhileChop : false, // if chop is off, treat all hints as not chop
                    isNegativeTip: false,
                    givenInRound: SettingsModel.shared.isShowingHistory ? note.round : nil
                )
            case .negativeHint(.suite(let suite)):
                SuiteHintViewModel(
                    suite: suite,
                    touchedWhileChop: false,  // negative tips are untouched
                    isNegativeTip: true,
                    givenInRound: SettingsModel.shared.isShowingHistory ? note.round : nil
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

        guard SettingsModel.shared.multiSetting else {
            // Skip multi implications if multi is off :)
            return tips.sorted()
        }

        if includedSuites.count <= 1 && !excludedSuites.isEmpty {
            // Not multi - add negative tips with "not multi"
            tips.insert(
                SuiteHintViewModel(
                    suite: .multi,
                    touchedWhileChop: false, // implicit multi can not be traced to any touch
                    isNegativeTip: true,
                    givenInRound: nil
                )
            )
        }

        if includedSuites.count >= 1 && excludedSuites.isEmpty {
            /// Is multi - add is multi tip
            tips.insert(
                SuiteHintViewModel(
                    suite: .multi,
                    touchedWhileChop: false, // implicit multi can not be traced to any touch
                    isNegativeTip: false,
                    givenInRound: nil
                )
            )
        }

        return tips.sorted()
    }
}

// MARK: Implicit Hints

extension Card {
    struct ImplicitHintViewModel: Hashable {
        enum Modifier: Hashable {
            case negation
        }

        var modifier: Modifier?
        var suites: [Note.Suite]
        var ranks: [Note.Rank]
    }

    var implicitTips: [ImplicitHintViewModel] {
        positiveImplicitTips + negativeImplicitTips
    }

    private var negativeImplicitTips: [ImplicitHintViewModel] {
        let implicitTips: [(Note.Suite, Note.Rank)] = notes.compactMap { note in
            switch note.hint {
            case let .negativeImplicit(suite, rank):
                return (suite, rank)
            default:
                return nil
            }
        }

        let implicitTipsGroupedBySuite = groupBySuite(implicitTips, isNegated: true)
        let implicitTipsGroupedByRank = groupByRank(implicitTips, isNegated: true)

        if implicitTipsGroupedBySuite.count < implicitTipsGroupedByRank.count {
            return implicitTipsGroupedBySuite
        } else {
            return implicitTipsGroupedByRank
        }
    }

    private var positiveImplicitTips: [ImplicitHintViewModel] {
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

    private func groupBySuite(_ tips: [(Note.Suite, Note.Rank)], isNegated: Bool = false) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedBySuite: [ImplicitHintViewModel] = []

        Note.Suite.allCases.forEach { suite in
            implicitTipsGroupedBySuite.append(
                (
                    .init(
                        modifier: isNegated ? .negation : nil,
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

    private func groupByRank(_ tips: [(Note.Suite, Note.Rank)], isNegated: Bool = false) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedByRank: [ImplicitHintViewModel] = []

        Note.Rank.allCases.forEach { rank in
            implicitTipsGroupedByRank.append(
                (
                    .init(
                        modifier: isNegated ? .negation : nil,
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
