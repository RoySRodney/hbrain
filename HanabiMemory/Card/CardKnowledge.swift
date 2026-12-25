/// Possibilities before the picker filters out disabled variants.
/// Implicit notes are player guesses and never constrain this evidence.
struct CardKnowledge {
    private(set) var ranks = Set(Note.Rank.allCases)
    private(set) var suits = Set(Note.Suite.allCases)
    private(set) var includedSuits = Set<Note.Suite>()
    private(set) var excludedSuits = Set<Note.Suite>()
    private(set) var hasExplicitRank = false

    init(notes: [Note]) {
        var excludedRanks = Set<Note.Rank>()
        for note in notes {
            switch note.hint {
            case .explicitHint(.rank(let rank)):
                hasExplicitRank = true
                ranks.formIntersection([rank])
            case .negativeHint(.rank(let rank)):
                excludedRanks.insert(rank)
            case .explicitHint(.suite(let suit)) where suit.canBeHintedDirectly:
                includedSuits.insert(suit)
            case .negativeHint(.suite(let suit)) where suit.canBeHintedDirectly:
                excludedSuits.insert(suit)
            default:
                continue
            }
        }

        if !hasExplicitRank { ranks.subtract(excludedRanks) }
        // Every color matches multi, and no color matches black.
        for suit in includedSuits { suits.formIntersection([suit, .multi]) }
        if !excludedSuits.isEmpty {
            suits.subtract(excludedSuits)
            suits.remove(.multi)
        }
    }

    var orderedRanks: [Note.Rank] { Note.Rank.allCases.filter(ranks.contains) }
    var orderedSuits: [Note.Suite] { Note.Suite.allCases.filter(suits.contains) }
}
