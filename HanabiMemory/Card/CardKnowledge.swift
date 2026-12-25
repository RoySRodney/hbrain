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

extension CardKnowledge {
    enum Eligibility {
        case excluded, optional, required
    }

    func possibleSuits(using rules: GameRules) -> [Note.Suite] {
        orderedSuits.filter(rules.includes)
    }

    func eligibility(for hint: Note.ExplicitHint, using rules: GameRules) -> Eligibility {
        switch hint {
        case .rank(let rank):
            guard ranks.contains(rank) else { return .excluded }
            return hasExplicitRank ? .required : .optional
        case .suite(let suit):
            guard suit.canBeHintedDirectly else { return .excluded }
            let candidates = possibleSuits(using: rules)
            guard candidates.contains(suit) || candidates.contains(.multi) else { return .excluded }
            // Only positive evidence forces a selection. Negative clues alone stay optional.
            return includedSuits.contains(suit) || candidates == [.multi] ? .required : .optional
        }
    }

    var isDefinitelyMulti: Bool { suits == [.multi] }
    var isDefinitelyBlack: Bool { suits == [.black] }
}
