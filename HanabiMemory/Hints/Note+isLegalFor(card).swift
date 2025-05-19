//
//  Note+isLegalFor(card).swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//

import Foundation

extension Note.ExplicitHint {
    func isLegalFor(card: Card) -> Bool {
        switch self {
        case .suite(let suite):
            suite.isLegalFor(card: card)
        case .rank(let rank):
            rank.isLegalFor(card: card)
        }
    }
}

private extension Note.Suite {
    func isLegalFor(card: Card) -> Bool {
        let isMultiVariant = SettingsModel.shared.multiSetting

        if isMultiVariant {
            return multiVariantOnlyIsLegalFor(card: card)
        }

        return noVariantsIsLegalFor(card: card)

    }

    private func multiVariantOnlyIsLegalFor(card: Card) -> Bool {
        var tippedSuites = Set<Note.Suite>()
        var excludedSuites = Set<Note.Suite>()

        for note in card.notes {
            switch note.hint {
            case .explicitHint(.suite(let suite)):
                if suite == self { return true }
                tippedSuites.insert(suite)
            case .negativeHint(.suite(let suite)):
                if suite == self { return false }
                excludedSuites.insert(suite)
            default:
                break
            }
        }

        // Since we exit the for loop without returning, no tip explicitly concerns this suite, so we only need to determine multi status

        if excludedSuites.isEmpty {
            return true // Multi is possible
        }

        // Starting here: multi eliminated

        if tippedSuites.isEmpty {
            // No other tip eliminates this suite
            return true
        }

        // Another tip eliminates this suite
        return false
    }

    private func noVariantsIsLegalFor(card: Card) -> Bool {
        for note in card.notes {
            switch note.hint {
            case .explicitHint(.suite(let suite)):
                if suite != self { return false }
            case .negativeHint(.suite(let suite)):
                if suite == self { return false }
            default:
                break
            }
        }

        return true
    }
}

private extension Note.Rank {
    func isLegalFor(card: Card) -> Bool {
        for note in card.notes {
            switch note.hint {
            case .explicitHint(.rank(let rank)):
                if rank != self { return false }
            case .negativeHint(.rank(let rank)):
                if rank == self { return false }
            default:
                break
            }
        }

        return true
    }
}
