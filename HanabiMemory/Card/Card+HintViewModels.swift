extension Card {
    struct RankHintViewModel: Hashable {
        let rank: Note.Rank
        var touchedWhileChop: Bool
        let isNegativeHint: Bool
        let givenInRound: Round?
    }

    struct SuitHintViewModel: Hashable {
        let suit: Note.Suit
        var touchedWhileChop: Bool
        let isNegativeHint: Bool
        let givenInRound: Round?
    }

    struct ImplicitHintViewModel: Hashable, Identifiable {
        enum Group: Hashable {
            case rank(Note.Rank)
            case suit(Note.Suit)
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

        var suits: [Note.Suit]
        var ranks: [Note.Rank]
    }
}

struct CardHints {
    let ranks: [Card.RankHintViewModel]
    let suits: [Card.SuitHintViewModel]
    let implicit: [Card.ImplicitHintViewModel]

    init(card: Card, showChop: Bool, showHistory: Bool, rules: GameRules, showAllRanks: Bool = false) {
        let knowledge = CardKnowledge(notes: card.notes)
        var rankHints = Set<Card.RankHintViewModel>()
        var suitHints = Set<Card.SuitHintViewModel>()
        var groups: [Context: [Possibility]] = [:]

        for note in card.notes {
            let hint: Note.ExplicitHint
            let negative: Bool
            switch note.hint {
            case .explicitHint(let value):
                hint = value
                negative = false
            case .negativeHint(let value):
                hint = value
                negative = true
            case let .implicit(suit, rank, modifier, condition):
                guard knowledge.suits.contains(suit), knowledge.ranks.contains(rank) else { continue }
                let context = Context(modifier: modifier, condition: condition)
                groups[context, default: []].append((suit, rank))
                continue
            }

            let chop = showChop && !negative && note.touchedWhileChop
            let round = showHistory ? note.round : nil
            switch hint {
            case .rank(let rank):
                guard showAllRanks || !negative || !knowledge.hasExplicitRank else { continue }
                rankHints.insert(.init(rank: rank, touchedWhileChop: chop,
                                       isNegativeHint: negative, givenInRound: round))
            case .suit(let suit):
                suitHints.insert(.init(suit: suit, touchedWhileChop: chop,
                                       isNegativeHint: negative, givenInRound: round))
            }
        }

        func addVariant(_ suit: Note.Suit, negative: Bool) {
            suitHints.insert(.init(suit: suit, touchedWhileChop: false,
                                   isNegativeHint: negative, givenInRound: nil))
        }

        let included = knowledge.includedSuits.count
        let hasExclusions = !knowledge.excludedSuits.isEmpty
        if rules.isMulticolorEnabled {
            if hasExclusions && included <= 1 {
                addVariant(.multi, negative: true)
            } else if !hasExclusions && included > 0 {
                addVariant(.multi, negative: false)
            }
        }
        if rules.isBlackSuitEnabled && (included > 0 || hasExclusions) {
            addVariant(.black, negative: included > 0)
        }

        ranks = rankHints.sorted()
        suits = suitHints.sorted()
        implicit = Self.contexts.flatMap { context in
            guard let options = groups[context] else { return [Card.ImplicitHintViewModel]() }
            return Self.group(options, context: context)
        }
    }

    private typealias Possibility = (suit: Note.Suit, rank: Note.Rank)

    private struct Context: Hashable {
        let modifier: NoteModifier?
        let condition: NoteCondition?
    }

    // Keep display order stable, with unmodified and unconditional notes last.
    private static let contexts: [Context] = {
        let modifiers: [NoteModifier?] = NoteModifier.allCases + [nil]
        let conditions: [NoteCondition?] = NoteCondition.allCases + [nil]
        return modifiers.flatMap { modifier in
            conditions.map { Context(modifier: modifier, condition: $0) }
        }
    }()

    private static func group(_ options: [Possibility], context: Context) -> [Card.ImplicitHintViewModel] {
        let bySuit = Dictionary(grouping: options, by: { $0.suit })
        let byRank = Dictionary(grouping: options, by: { $0.rank })

        // Use the fewest rows. Equal counts historically favor grouping by rank.
        if bySuit.count < byRank.count {
            return bySuit.keys.sorted().map { suit in
                .init(group: .suit(suit), modifier: context.modifier, condition: context.condition,
                      suits: [suit], ranks: bySuit[suit, default: []].map { $0.rank })
            }
        }
        return byRank.keys.sorted().map { rank in
            .init(group: .rank(rank), modifier: context.modifier, condition: context.condition,
                  suits: byRank[rank, default: []].map { $0.suit }, ranks: [rank])
        }
    }
}
