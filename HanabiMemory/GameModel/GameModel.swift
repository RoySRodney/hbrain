import Foundation
import Observation
import OSLog

typealias Round = Int

@Observable
final class GameModel {
    typealias GameHistory = [RoundState]

    struct RoundState: Hashable, Codable {
        enum CodingKeys: String, CodingKey {
            case currentRound, cards, handCards, lastAction
        }

        var currentRound: Round = 1
        /// IDs are stable indices into this append-only collection.
        var cards: [Card] = []
        var handCards: [Card.ID] = []
        var lastAction: GameAction = .legacy("")

        var isValid: Bool {
            currentRound > 0 &&
            cards.indices.allSatisfy { cards[$0].id == $0 } &&
            handCards.allSatisfy(cards.indices.contains) &&
            Set(handCards).count == handCards.count
        }

        mutating func draw() {
            let id = cards.count
            cards.append(Card(id: id))
            handCards.append(id)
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
    var handCards: [Card.ID] { current.handCards }
    var resolvedHandCards: [Card] { handCards.map { cards[$0] } }

    /// The newest card occupies slot one in the history's left-to-right convention.
    private func slot(of id: Card.ID) -> Int? {
        handCards.firstIndex(of: id).map { handCards.count - $0 }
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
            state.handCards.removeAll { $0 == id }
            state.draw()
            state.currentRound += 1
        }
    }

    func markExplicitHint(_ hint: Note.ExplicitHint, cardIds: Set<Card.ID>, touchCards: Bool = true) {
        guard !handCards.isEmpty, cardIds.isSubset(of: handCards) else { return }
        let chop = chopPosition
        let slots = cardIds.compactMap(slot(of:)).sorted()
        record(.receivedHint(hint, slots: slots, marksCards: touchCards)) { state in
            for (index, id) in state.handCards.enumerated() {
                let selected = cardIds.contains(id)
                var note = Note(
                    round: state.currentRound,
                    hint: selected ? .explicitHint(hint) : .negativeHint(hint)
                )
                if selected && !touchCards { note.modifiers.insert(.noTouch) }
                if selected && index == chop { note.modifiers.insert(.touchedWhileChop) }
                state.cards[id].notes.append(note)
            }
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

    func giveTip() {
        guard !handCards.isEmpty else { return }
        record(.gaveHint) { $0.currentRound += 1 }
    }
}

extension GameModel {
    var chopPosition: Int? {
        handCards.firstIndex { !cards[$0].isChopMoved && !cards[$0].isActive }
    }

    func isChop(card: Card) -> Bool {
        isChop(cardId: card.id)
    }

    func isChop(cardId: Card.ID) -> Bool {
        guard let chopPosition else { return false }
        return handCards[chopPosition] == cardId
    }

    func setChopMove(for card: Card, value: Bool) {
        guard let position = slot(of: card.id), cards[card.id].isChopMoved != value else { return }
        record(.changedChop(slot: position, moved: value)) {
            $0.cards[card.id].isChopMoved = value
        }
    }
}
