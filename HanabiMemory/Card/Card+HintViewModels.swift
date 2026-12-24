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
                    touchedWhileChop: SettingsModel.shared.chopSetting.isEnabled ? note.touchedWhileChop : false, // if chop is off, treat all hints as not chop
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
                    touchedWhileChop: SettingsModel.shared.chopSetting.isEnabled ? note.touchedWhileChop : false, // if chop is off, treat all hints as not chop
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

        if SettingsModel.shared.multiSetting {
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
        }

        if SettingsModel.shared.blackSetting {
            if !includedSuites.isEmpty {
                tips.insert(
                    SuiteHintViewModel(
                        suite: .black,
                        touchedWhileChop: false,
                        isNegativeTip: true,
                        givenInRound: nil
                    )
                )
            } else if !excludedSuites.isEmpty {
                tips.insert(
                    SuiteHintViewModel(
                        suite: .black,
                        touchedWhileChop: false,
                        isNegativeTip: false,
                        givenInRound: nil
                    )
                )
            }
        }

        return tips.sorted()
    }
}

// MARK: Implicit Hints

extension Card {
    struct ImplicitHintViewModel: Hashable, Identifiable {
        enum Group: Hashable {
            case rank(Note.Rank)
            case suite(Note.Suite)
        }

        struct ID: Hashable {
            let modifier: NoteModifier?
            let condition: NoteCondition?
            let group: Group
        }

        let group: Group
        var id: ID { ID(modifier: modifier, condition: condition, group: group) }


        var modifier: NoteModifier?
        var condition: NoteCondition?

        var suites: [Note.Suite]
        var ranks: [Note.Rank]
    }

    // A LOT OF ROOM FOR OPTIMISATION AND TESTING. LOL.

    var implicitTips: [ImplicitHintViewModel] {
        allTipGroupingCombinations.flatMap { modifier, condition in
            groupedImplicitTips(modifier: modifier, condition: condition)
        }
    }

    /// For current presentation logic, we can only group tips which have the same modifier and condition.
    /// So we much attempt grouping for every possible combination.
    private var allTipGroupingCombinations: [(NoteModifier?, NoteCondition?)] {
        let allModifiers: [NoteModifier?] = NoteModifier.allCases + [nil]
        let allConditions: [NoteCondition?] = NoteCondition.allCases + [nil]

        return allModifiers.flatMap { modifier in
            allConditions.map { condition in
                (modifier, condition)
            }
        }
    }

    private func groupedImplicitTips(modifier: NoteModifier?, condition: NoteCondition?) -> [ImplicitHintViewModel] {
        let implicitTips = filterImplicitTips(modifier: modifier, condition: condition)

        // Return whichever grouping is more efficient by comparing both options
        let implicitTipsGroupedBySuite = groupBySuite(implicitTips, modifier: modifier, condition: condition)
        let implicitTipsGroupedByRank = groupByRank(implicitTips, modifier: modifier, condition: condition)

        if implicitTipsGroupedBySuite.count < implicitTipsGroupedByRank.count {
            return implicitTipsGroupedBySuite
        } else {
            return implicitTipsGroupedByRank
        }
    }

    private func filterImplicitTips(modifier: NoteModifier?, condition: NoteCondition?) -> [(Note.Suite, Note.Rank)] {
        let remainingPossibilities = remainingPossibilities

        return notes.compactMap { note in
            switch note.hint {
            case .implicit(let suite, let rank, modifier, condition):
                let noteValue = (suite, rank)
                return remainingPossibilities.contains { $0 == noteValue } ? noteValue : nil
            default:
                return nil
            }
        }
    }

    private func groupBySuite(_ tips: [(Note.Suite, Note.Rank)], modifier: NoteModifier?, condition: NoteCondition?) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedBySuite: [ImplicitHintViewModel] = []

        Note.Suite.allCases.forEach { suite in
            implicitTipsGroupedBySuite.append(
                (
                    .init(
                        group: .suite(suite),
                        modifier: modifier,
                        condition: condition,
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

    private func groupByRank(_ tips: [(Note.Suite, Note.Rank)], modifier: NoteModifier?, condition: NoteCondition?) -> [ImplicitHintViewModel] {
        var implicitTipsGroupedByRank: [ImplicitHintViewModel] = []

        Note.Rank.allCases.forEach { rank in
            implicitTipsGroupedByRank.append(
                (
                    .init(
                        group: .rank(rank),
                        modifier: modifier,
                        condition: condition,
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
