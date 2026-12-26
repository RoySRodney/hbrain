import Observation
import Foundation

enum GameInteraction {
    case idle
    case playing
    case departing(Card.ID)
    /// UUID to create new view for each edit
    case editing(Card, UUID)
    case hinting(HintSelection)

    var isIdle: Bool {
        if case .idle = self { return true }
        return false
    }

    var isPlaying: Bool {
        switch self {
        case .playing, .departing: return true
        default: return false
        }
    }

    var departingCardID: Card.ID? {
        if case .departing(let id) = self { return id }
        return nil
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
    var addNegativeHints = true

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

    func quickHintCards(for target: Card.ID) -> Set<Card.ID> {
        required.union([target])
    }

    func toggle(_ id: Card.ID) {
        guard allowed.contains(id), !required.contains(id) else { return }
        selected.formSymmetricDifference([id])
    }
}
