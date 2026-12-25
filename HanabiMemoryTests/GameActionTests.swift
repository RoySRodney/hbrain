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
