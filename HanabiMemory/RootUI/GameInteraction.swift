import Observation
import Foundation

enum GameInteraction {
    case idle
    case playing
    /// UUID to create new view for each edit
    case editing(Card, UUID)
    case hinting(HintSelection)

    var isIdle: Bool {
        if case .idle = self { return true }
        return false
    }

    var isPlaying: Bool {
        if case .playing = self { return true }
        return false
    }

    var selection: HintSelection? {
        if case .hinting(let selection) = self { return selection }
        return nil
    }
}

@Observable
final class HintSelection {
    let hint: Note.ExplicitHint
    let allowed: Set<Card.ID>
    let required: Set<Card.ID>
    private(set) var selected: Set<Card.ID>
    var marksCards = true

    init(hint: Note.ExplicitHint, hand: [Card], rules: GameRules) {
        self.hint = hint
        var eligible = Set<Card.ID>()
        var mandatory = Set<Card.ID>()
        for card in hand {
            let knowledge = CardKnowledge(notes: card.notes)
            switch knowledge.eligibility(for: hint, using: rules) {
            case .excluded: continue
            case .required: mandatory.insert(card.id)
            case .optional: break
            }
            eligible.insert(card.id)
        }
        allowed = eligible
        required = mandatory
        selected = mandatory
    }

    func toggle(_ id: Card.ID) {
        guard allowed.contains(id), !required.contains(id) else { return }
        selected.formSymmetricDifference([id])
    }
}
