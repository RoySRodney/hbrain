import Testing
@testable import H_Brain

struct CardKnowledgeTests {
    private func card(_ hints: Note.Hint...) -> Card {
        Card(id: 0, notes: hints.map { Note(round: 1, hint: $0) })
    }

    private func display(_ card: Card, variants: Bool = false) -> CardHints {
        CardHints(card: card, showChop: false, showHistory: false, rules: GameRules(isMulticolorEnabled: variants, isBlackSuitEnabled: variants))
    }

    @Test func suitEvidenceDistinguishesBlackAndMulti() {
        let positive = Note.Hint.explicitHint(.suite(.blue))
        let negative = Note.Hint.negativeHint(.suite(.red))
        #expect(CardKnowledge(notes: card(positive).notes).suits == [.blue, .multi])
        #expect(CardKnowledge(notes: card(positive, negative).notes).suits == [.blue])
        let excluded = CardKnowledge(notes: card(negative).notes)
        #expect(excluded.suits.contains(.black))
        #expect(!excluded.suits.contains(.multi))
        #expect(!excluded.suits.contains(.red))
        let twoColors = card(positive, .explicitHint(.suite(.green)))
        #expect(CardKnowledge(notes: twoColors.notes).suits == [.multi])
    }

    @Test func displayOptionsDoNotChangeAvailableNotes() {
        let source = card(
            .explicitHint(.suite(.blue)), .negativeHint(.rank(.one)),
            .implicit(.multi, .two, nil, nil), .implicit(.blue, .one, nil, nil),
            .implicit(.black, .two, nil, nil)
        )
        let normal = display(source)
        let variants = display(source, variants: true)
        #expect(normal.suits.map(\.suite) == [.blue])
        #expect(variants.suits.map(\.suite) == [.black, .blue, .multi])
        #expect(variants.suits.first?.isNegativeTip == true)
        #expect(variants.implicit == normal.implicit)
        #expect(normal.implicit.count == 1)
        #expect(normal.implicit.first?.suites == [.multi])
        #expect(normal.implicit.first?.ranks == [.two])
    }

    @Test func repeatedRanksCollapseUnlessHistoryIsVisible() {
        var source = card(.negativeHint(.rank(.one)), .explicitHint(.rank(.three)))
        source.notes[1].modifiers.insert(.touchedWhileChop)
        source.notes.append(Note(round: 3, hint: .explicitHint(.rank(.three))))
        let compact = display(source)
        #expect(compact.ranks.map(\.rank) == [.three])
        #expect(compact.ranks.first?.touchedWhileChop == false)
        let detailed = CardHints(card: source, showChop: true, showHistory: true, rules: GameRules(isMulticolorEnabled: false))
        #expect(detailed.ranks.compactMap(\.givenInRound) == [1, 3])
        #expect(detailed.ranks.map(\.touchedWhileChop) == [true, false])
        #expect(CardKnowledge(notes: source.notes).orderedRanks == [.three])
    }

    @Test func notesGroupByFewestRowsWithinEachContext() {
        let source = card(
            .implicit(.green, .one, nil, nil), .implicit(.green, .two, nil, nil),
            .implicit(.red, .two, nil, .save), .implicit(.blue, .two, nil, .save),
            .implicit(.green, .one, .negation, nil)
        )
        let rows = display(source).implicit
        #expect(rows.map(\.group) == [.rank(.one), .rank(.two), .suite(.green)])
        #expect(rows.map(\.modifier) == [.negation, nil, nil])
        #expect(rows.map(\.condition) == [nil, .save, nil])
        #expect(rows.last?.ranks == [.one, .two])
        #expect(Set(rows.map(\.id)).count == 3)
    }
}

extension CardKnowledgeTests {
    @Test func pickerAndHintEligibilityAgreeOnSpecialSuits() {
        let rules = GameRules(isBlackSuitEnabled: true)
        let colors = Note.Suite.allCases.filter(\.canBeHintedDirectly)
        let black = CardKnowledge(notes: colors.map { Note(round: 1, hint: .negativeHint(.suite($0))) })
        let multi = CardKnowledge(notes: colors.prefix(2).map { Note(round: 1, hint: .explicitHint(.suite($0))) })
        #expect(black.isDefinitelyBlack && multi.isDefinitelyMulti)
        #expect(black.possibleSuits(using: rules) == [.black])
        #expect(black.possibleSuits(using: GameRules()).isEmpty)
        for color in colors {
            #expect(black.eligibility(for: .suite(color), using: rules) == .excluded)
            #expect(multi.eligibility(for: .suite(color), using: rules) == .required)
        }
    }
}
