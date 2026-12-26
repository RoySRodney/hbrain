/// Possibilities before the picker filters out disabled variants.
/// Implicit notes are player guesses and never constrain this evidence.
struct CardKnowledge {
    private(set) var ranks = Set(Note.Rank.allCases)
    private(set) var suits = Set(Note.Suit.allCases)
    private(set) var includedSuits = Set<Note.Suit>()
    private(set) var excludedSuits = Set<Note.Suit>()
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
            case .explicitHint(.suit(let suit)) where suit.canBeHintedDirectly:
                includedSuits.insert(suit)
            case .negativeHint(.suit(let suit)) where suit.canBeHintedDirectly:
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
    var orderedSuits: [Note.Suit] { Note.Suit.allCases.filter(suits.contains) }
}

extension CardKnowledge {
    struct Identity: Equatable {
        let rank: Note.Rank
        let suit: Note.Suit
    }

    func identity(using rules: GameRules) -> Identity? {
        guard ranks.count == 1, let rank = ranks.first else { return nil }
        let candidates = possibleSuits(using: rules)
        guard candidates.count == 1, let suit = candidates.first else { return nil }
        return Identity(rank: rank, suit: suit)
    }

    enum Eligibility {
        case excluded, optional, required
    }

    func possibleSuits(using rules: GameRules) -> [Note.Suit] {
        orderedSuits.filter(rules.includes)
    }

    func eligibility(for hint: Note.ExplicitHint, using rules: GameRules) -> Eligibility {
        switch hint {
        case .rank(let rank):
            guard ranks.contains(rank) else { return .excluded }
            return hasExplicitRank ? .required : .optional
        case .suit(let suit):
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
