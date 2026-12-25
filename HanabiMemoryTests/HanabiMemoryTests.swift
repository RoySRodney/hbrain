import Foundation
import Testing
@testable import H_Brain

@MainActor
struct HanabiMemoryTests {
    @Test func playAndUndoRestoreTheWholeHand() {
        let game = GameModel()
        game.startGame(handSize: 4)
        let opening = game.gameHistory
        game.playCard(id: 1)
        #expect(game.handCards == [0, 2, 3, 4])
        #expect(game.currentRound == 2)
        #expect(!game.wasInStartingHand(game.cards[4]))
        game.undo()
        game.undo()
        #expect(game.gameHistory == opening)
        #expect(game.handCards == [0, 1, 2, 3])
        #expect(game.currentRound == 1)
    }

    @Test func hintUsesOriginalChopAndOrderedSlots() {
        let game = GameModel()
        game.startGame(handSize: 3)
        game.markExplicitHint(.rank(.three), cardIds: [0, 1])
        #expect(game.cards[0].notes.first?.touchedWhileChop == true)
        #expect(game.cards[1].notes.first?.touchedWhileChop == false)
        #expect(game.cards[2].notes.first?.hint == .negativeHint(.rank(.three)))
        #expect(game.isChop(cardId: 2))
        #expect(game.gameHistory.last?.lastAction == "Rank hint: three touching cards in slots 2, 3 (from left)")
        game.markExplicitHint(.suite(.blue), cardIds: [2], touchCards: false)
        #expect(game.isChop(cardId: 2))
        #expect(game.currentRound == 1)
    }

    @Test func staleAndUnchangedActionsDoNotCreateUndoSteps() {
        let game = GameModel()
        game.startGame(handSize: 2)
        game.playCard(id: 0)
        let history = game.gameHistory
        game.playCard(id: 0)
        game.updateCard(card: game.cards[1])
        game.markExplicitHint(.rank(.one), cardIds: [0, 1])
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
        game.giveTip()
        let restored = GameModel(saveURL: url)
        #expect(restored.currentRound == 2)
        restored.undo()
        #expect(GameModel(saveURL: url).gameHistory == expected)
        restored.startGame(handSize: 5)
        #expect(GameModel(saveURL: url).gameHistory.count == 1)
    }

    @Test func chopHintsSortFirstAndNeverBeforeThemselves() {
        let rank = Card.RankHintViewModel(
            rank: .one, touchedWhileChop: true, isNegativeTip: false, givenInRound: 1
        )
        var ordinary = rank
        ordinary.touchedWhileChop = false
        #expect(!(rank < rank))
        #expect([ordinary, rank].sorted() == [rank, ordinary])
        let suite = Card.SuiteHintViewModel(
            suite: .blue, touchedWhileChop: true, isNegativeTip: false, givenInRound: nil
        )
        #expect(!(suite < suite))
    }
}
