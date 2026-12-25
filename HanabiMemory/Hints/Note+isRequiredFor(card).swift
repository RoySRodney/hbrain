extension Note.ExplicitHint {
    func isRequiredFor(card: Card, multi: Bool) -> Bool {
        if card.notes.contains(where: { $0.hint == .explicitHint(self) }) {
            return true
        }

        // Two different positive suit hints identify a multicolor card.
        guard multi, isSuite else { return false }
        let suits = card.notes.compactMap { note -> Note.Suite? in
            guard case .explicitHint(.suite(let suit)) = note.hint else { return nil }
            return suit
        }
        return Set(suits).count > 1
    }
}
