import Foundation
import Testing
@testable import H_Brain

struct GameActionTests {
    @Test func typedActionsRoundTripWithSlotsAndMarking() throws {
        let game = GameModel()
        game.startGame(handSize: 4)
        game.receiveHint(.suit(.red), cardIDs: [0, 3], touchCards: false)
        game.giveHint()
        game.playCard(id: 1)
        let data = try JSONEncoder().encode(game.gameHistory)
        let restored = try JSONDecoder().decode(GameModel.GameHistory.self, from: data)
        #expect(restored.map(\.lastAction) == [
            .started(handSize: 4), .receivedHint(.suit(.red), slots: [1, 4], marksCards: false),
            .gaveHint, .played(slot: 3)
        ])
    }
}

struct HistoryRoundTests {
    @Test func openingHandsAndActions() {
        let game = GameModel()
        game.startGame(handSize: 4)
        game.receiveHint(.suit(.blue), cardIDs: [0], touchCards: false)
        game.playCard(id: 1)
        game.giveHint()
        let saved = game.gameHistory
        let rounds = HistoryRound.group(saved)
        #expect(rounds.map { $0.steps.count } == [3, 2, 1])
        #expect(rounds[0].steps.last == rounds[1].steps.first)
        #expect(rounds[1].steps.last == rounds[2].steps.first)
        #expect(rounds[1].detail(at: 0, newestFirst: true).ids.isEmpty)
        #expect(rounds[0].detail(at: 2, newestFirst: true).ids == [4])
        let hint = rounds[0].detail(at: 1, newestFirst: true)
        #expect(hint.ids == [0])
        #expect(hint.summary.contains("Card 4 · Unmarked"))
        #expect(rounds[0].detail(at: 1, newestFirst: false).summary.contains("Card 1"))
        #expect(game.gameHistory == saved)
    }
}
