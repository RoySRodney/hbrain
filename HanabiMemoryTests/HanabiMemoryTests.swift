import Foundation
import Testing
@testable import H_Brain

@MainActor
struct HanabiMemoryTests {
    @Test func hintPreviewMatchesCommitWithoutChangingHistory() {
        for negative in [true, false] {
            for touch in [true, false] {
                let game = GameModel()
                game.startGame(handSize: 4)
                let before = game.gameHistory
                let preview = game.previewHint(.rank(.three), cardIDs: [1], touchCards: touch, addNegativeHints: negative)
                #expect(game.gameHistory == before)
                #expect(preview[0].notes.isEmpty == !negative)
                #expect(preview[1].isActive == touch)
                game.receiveHint(.rank(.three), cardIDs: [1], touchCards: touch, addNegativeHints: negative)
                #expect(game.hand == preview)
            }
        }
    }

    @Test func playAndUndoRestoreTheWholeHand() {
        let game = GameModel()
        game.startGame(handSize: 4)
        let opening = game.gameHistory
        game.playCard(id: 1)
        #expect(game.handCardIDs == [0, 2, 3, 4])
        #expect(game.currentRound == 2)
        #expect(!game.wasInStartingHand(game.cards[4]))
        game.undo()
        game.undo()
        #expect(game.gameHistory == opening)
        #expect(game.handCardIDs == [0, 1, 2, 3])
        #expect(game.currentRound == 1)
    }

    @Test func hintUsesOriginalChopAndOrderedSlots() {
        let game = GameModel()
        game.startGame(handSize: 3)
        game.receiveHint(.rank(.three), cardIDs: [0, 1])
        #expect(game.cards[0].notes.first?.touchedWhileChop == true)
        #expect(game.cards[1].notes.first?.touchedWhileChop == false)
        #expect(game.cards[2].notes.first?.hint == .negativeHint(.rank(.three)))
        #expect(game.isChop(cardID: 2))
        #expect(game.gameHistory.last?.lastAction.description == "Rank hint: three touching cards in slots 2, 3 (from left)")
        game.receiveHint(.suit(.blue), cardIDs: [2], touchCards: false)
        #expect(game.isChop(cardID: 2))
        #expect(game.currentRound == 1)
    }

    @Test func staleAndUnchangedActionsDoNotCreateUndoSteps() {
        let game = GameModel()
        game.startGame(handSize: 2)
        game.playCard(id: 0)
        let history = game.gameHistory
        game.playCard(id: 0)
        game.updateCard(card: game.cards[1])
        game.receiveHint(.rank(.one), cardIDs: [0, 1])
        game.setChopMove(for: game.cards[1], value: false)
        #expect(game.gameHistory == history)
    }

    @Test func savedHistorySurvivesUndoAndRestart() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("game.json")
        let game = GameModel(saveURL: url)
        game.startGame(handSize: 3)
        game.setChopMove(for: game.cards[0], value: true)
        let expected = game.gameHistory
        game.giveHint()
        let restored = GameModel(saveURL: url)
        #expect(restored.currentRound == 2)
        restored.undo()
        #expect(GameModel(saveURL: url).gameHistory == expected)
        restored.startGame(handSize: 5)
        #expect(GameModel(saveURL: url).gameHistory.count == 1)
    }

    @Test func chopHintsSortFirstAndNeverBeforeThemselves() {
        let rank = Card.RankHintViewModel(
            rank: .one, touchedWhileChop: true, isNegativeHint: false, givenInRound: 1
        )
        var ordinary = rank
        ordinary.touchedWhileChop = false
        #expect(!(rank < rank))
        #expect([ordinary, rank].sorted() == [rank, ordinary])
        let suit = Card.SuitHintViewModel(
            suit: .blue, touchedWhileChop: true, isNegativeHint: false, givenInRound: nil
        )
        #expect(!(suit < suit))
    }

    @Test func hintSelectionProtectsRequiredAndExcludedCards() {
        let game = GameModel()
        game.startGame(handSize: 3)
        game.receiveHint(.rank(.two), cardIDs: [0])
        game.playCard(id: 2)
        let draft = HintSelection(hint: .rank(.two), hand: game.hand, rules: GameRules(isMulticolorEnabled: false))
        #expect(draft.selected == [0])
        draft.toggle(0)
        draft.toggle(1)
        draft.toggle(3)
        #expect(draft.selected == [0, 3])
        draft.toggle(3)
        #expect(draft.selected == [0])
    }

    @Test func multiSuitRulesUseTheSelectedVariant() {
        var card = Card(id: 4)
        card.notes = [Note(round: 1, hint: .explicitHint(.suit(.blue)))]
        let red = Note.ExplicitHint.suit(.red)
        let knowledge = CardKnowledge(notes: card.notes)
        let standard = GameRules(isMulticolorEnabled: false)
        #expect(knowledge.eligibility(for: red, using: standard) == .excluded)
        #expect(knowledge.eligibility(for: red, using: GameRules()) == .optional)
        card.notes.append(Note(round: 2, hint: .explicitHint(.suit(.yellow))))
        #expect(HintSelection(hint: red, hand: [card], rules: GameRules()).selected == [4])
        #expect(CardKnowledge(notes: card.notes).eligibility(for: red, using: standard) == .excluded)
    }

    @Test func cancellingAHintDiscardsItsDraft() {
        let hand = [Card(id: 0)]
        var mode = GameInteraction.hinting(HintSelection(hint: .rank(.one), hand: hand, rules: GameRules(isMulticolorEnabled: false)))
        mode.selection?.toggle(0)
        mode.selection?.marksCards = false
        mode = .idle
        #expect(mode.selection == nil)
        mode = .hinting(HintSelection(hint: .rank(.one), hand: hand, rules: GameRules(isMulticolorEnabled: false)))
        #expect(mode.selection?.selected.isEmpty == true)
        #expect(mode.selection?.marksCards == true)
    }
}
