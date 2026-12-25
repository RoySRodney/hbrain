import Foundation
import Testing
@testable import H_Brain

struct GameActionTests {
    @Test func legacySnapshotRetainsItsTextAndCardIdentity() throws {
        let old = #"{"currentRound":1,"cards":[{"id":0,"notes":[],"isChopMoved":false}],"handCards":[0],"lastAction":"Started game."}"#
        let state = try JSONDecoder().decode(GameModel.RoundState.self, from: Data(old.utf8))
        #expect(state.lastAction == .legacy("Started game."))
        #expect(state.isValid)
    }

    @Test func typedActionsRoundTripWithSlotsAndMarking() throws {
        let game = GameModel()
        game.startGame(handSize: 4)
        game.markExplicitHint(.suite(.red), cardIds: [0, 3], touchCards: false)
        game.giveTip()
        game.playCard(id: 1)
        let data = try JSONEncoder().encode(game.gameHistory)
        let restored = try JSONDecoder().decode(GameModel.GameHistory.self, from: data)
        #expect(restored.map(\.lastAction) == [
            .started(handSize: 4), .receivedHint(.suite(.red), slots: [1, 4], marksCards: false),
            .gaveHint, .played(slot: 3)
        ])
    }
}
