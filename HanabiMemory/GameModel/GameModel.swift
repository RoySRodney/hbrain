import Foundation
import Observation
import OSLog

typealias Round = Int

@Observable
final class GameModel {
    typealias GameHistory = [RoundState]

    struct RoundState: Hashable, Codable {
        var currentRound: Round = 1
        /// IDs are stable indices into this append-only collection.
        var cards: [Card] = []
        var handCardIDs: [Card.ID] = []
        var lastAction: GameAction = .started(handSize: 0)

        var isValid: Bool {
            currentRound > 0 &&
            cards.indices.allSatisfy { cards[$0].id == $0 } &&
            handCardIDs.allSatisfy(cards.indices.contains) &&
            Set(handCardIDs).count == handCardIDs.count
        }

        mutating func draw() {
            let id = cards.count
            cards.append(Card(id: id))
            handCardIDs.append(id)
        }
    }

    private let store: GameHistoryStore?
    private(set) var gameHistory: GameHistory {
        didSet { store?.save(gameHistory) }
    }

    init(saveURL: URL? = nil) {
        let candidate = saveURL.map(GameHistoryStore.init(url:))
        let restored: GameHistory
        do {
            restored = try candidate?.load() ?? []
            store = candidate
        } catch {
            Logger(subsystem: "HanabiMemory", category: "Saves").error("Could not load game: \(error)")
            // Never replace an archive from a newer release with an empty game.
            store = error is GameHistoryStore.StoreError ? nil : candidate
            restored = []
        }
        gameHistory = restored
    }

    func finishPendingSaves() {
        store?.flush()
    }

    private var current: RoundState { gameHistory.last ?? RoundState() }
    var currentRound: Round { current.currentRound }
    var cards: [Card] { current.cards }
    var handCardIDs: [Card.ID] { current.handCardIDs }
    var hand: [Card] { handCardIDs.map { cards[$0] } }

    /// The newest card occupies slot one in the history's left-to-right convention.
    private func slot(of id: Card.ID) -> Int? {
        handCardIDs.firstIndex(of: id).map { handCardIDs.count - $0 }
    }

    private func record(_ action: GameAction, changes: (inout RoundState) -> Void) {
        var next = current
        changes(&next)
        next.lastAction = action
        gameHistory.append(next)
    }
}

extension GameModel: GameInteractor {
    func startGame(handSize: Int) {
        guard handSize > 0 else { return }
        var initial = RoundState(lastAction: .started(handSize: handSize))
        for _ in 0..<handSize { initial.draw() }
        gameHistory = [initial]
    }

    func playCard(id: Card.ID) {
        guard let position = slot(of: id) else { return }
        record(.played(slot: position)) { state in
            state.handCardIDs.removeAll { $0 == id }
            state.draw()
            state.currentRound += 1
        }
    }

    @discardableResult
    func receiveHint(_ hint: Note.ExplicitHint, cardIDs: Set<Card.ID>, touchCards: Bool = true,
                     addNegativeHints: Bool = true, rules: GameRules = GameRules()) -> Result<Void, HintFailure> {
        guard !handCardIDs.isEmpty, cardIDs.isSubset(of: handCardIDs) else { return .failure(.invalidSelection) }
        guard addNegativeHints || !cardIDs.isEmpty else { return .failure(.invalidSelection) }
        let slots = cardIDs.compactMap(slot(of:)).sorted()
        let updated = previewHint(hint, cardIDs: cardIDs, touchCards: touchCards, addNegativeHints: addNegativeHints)
        for (slot, card) in updated.enumerated() where addNegativeHints || cardIDs.contains(card.id) {
            let knowledge = CardKnowledge(notes: card.notes)
            guard !knowledge.ranks.isEmpty else { return .failure(.noRank(slot: slot)) }
            guard !knowledge.possibleSuits(using: rules).isEmpty else { return .failure(.noSuit(slot: slot)) }
            // Explicit ranks override exclusions for display, so check the prior evidence too.
            if case .rank(let rank) = hint {
                let prior = CardKnowledge(notes: cards[card.id].notes)
                guard cardIDs.contains(card.id) ? prior.ranks.contains(rank) : prior.ranks != [rank] else {
                    return .failure(.noRank(slot: slot))
                }
            }
        }
        record(.receivedHint(hint, slots: slots, marksCards: touchCards)) { state in
            for card in updated { state.cards[card.id] = card }
        }
        return .success(())
    }

    func previewHint(_ hint: Note.ExplicitHint, cardIDs: Set<Card.ID>, touchCards: Bool,
                     addNegativeHints: Bool) -> [Card] {
        let chop = chopPosition
        return hand.enumerated().map { index, original in
            let selected = cardIDs.contains(original.id)
            guard selected || addNegativeHints else { return original }
            var card = original
            var note = Note(round: currentRound, hint: selected ? .explicitHint(hint) : .negativeHint(hint))
            if selected && !touchCards { note.modifiers.insert(.noTouch) }
            if selected && index == chop { note.modifiers.insert(.touchedWhileChop) }
            card.notes.append(note)
            return card
        }
    }

    func updateCard(card: Card) {
        guard let position = slot(of: card.id), cards[card.id] != card else { return }
        record(.editedNotes(slot: position)) { $0.cards[card.id] = card }
    }

    func undo() {
        guard gameHistory.count > 1 else { return }
        gameHistory.removeLast()
    }

    func giveHint() {
        guard !handCardIDs.isEmpty else { return }
        record(.gaveHint) { $0.currentRound += 1 }
    }
}

extension GameModel {
    var chopPosition: Int? {
        handCardIDs.firstIndex { !cards[$0].isChopMoved && !cards[$0].isActive }
    }

    func isChop(card: Card) -> Bool {
        isChop(cardID: card.id)
    }

    func isChop(cardID: Card.ID) -> Bool {
        guard let chopPosition else { return false }
        return handCardIDs[chopPosition] == cardID
    }

    func setChopMove(for card: Card, value: Bool) {
        guard let position = slot(of: card.id), cards[card.id].isChopMoved != value else { return }
        record(.changedChop(slot: position, moved: value)) {
            $0.cards[card.id].isChopMoved = value
        }
    }
}
