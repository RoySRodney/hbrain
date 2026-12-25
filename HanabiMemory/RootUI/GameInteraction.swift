import Observation

enum GameInteraction {
    case idle
    case playing
    case editing(Card)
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

    init(hint: Note.ExplicitHint, hand: [Card], multi: Bool) {
        self.hint = hint
        let legal = hand.filter { hint.isLegalFor(card: $0, multi: multi) }
        allowed = Set(legal.map(\.id))
        let mandatory = Set(legal.filter { hint.isRequiredFor(card: $0, multi: multi) }.map(\.id))
        required = mandatory
        selected = mandatory
    }

    func toggle(_ id: Card.ID) {
        guard allowed.contains(id), !required.contains(id) else { return }
        selected.formSymmetricDifference([id])
    }
}
