import Foundation
import Testing
@testable import H_Brain

struct GameHistoryStoreTests {
    private func withStore(_ body: (GameHistoryStore) throws -> Void) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let store = GameHistoryStore(url: folder.appendingPathComponent("game.json"))
        defer {
            store.flush()
            try? FileManager.default.removeItem(at: folder)
        }
        try body(store)
    }

    @Test func rapidWritesRecoverLatestRestartEvenIfPrimaryIsCorrupt() throws {
        try withStore { store in
            let model = GameModel(saveURL: store.url)
            model.startGame(handSize: 4)
            for _ in 0..<20 { model.giveTip() }
            model.undo()
            model.startGame(handSize: 5)
            model.playCard(id: 1)
            store.flush()
            try Data("broken".utf8).write(to: store.url)
            #expect(try store.load() == model.gameHistory)
        }
    }

    @Test func futureArchiveIsPreserved() throws {
        try withStore { store in
            let future = Data(#"{"version":99}"#.utf8)
            try future.write(to: store.url)
            GameModel(saveURL: store.url).startGame(handSize: 4)
            store.flush()
            #expect(try Data(contentsOf: store.url) == future)
        }
    }

    @Test func loadingLegacyHistoryDoesNotRewriteItUntilAnAction() throws {
        try withStore { store in
            let old = Data(#"[{"currentRound":1,"cards":[{"id":0,"notes":[],"isChopMoved":false}],"handCards":[0],"lastAction":"Started game."}]"#.utf8)
            try old.write(to: store.url)
            let game = GameModel(saveURL: store.url)
            store.flush()
            #expect(try Data(contentsOf: store.url) == old)
            game.giveTip()
            #expect(try store.load().map(\.lastAction) == [.legacy("Started game."), .gaveHint])
        }
    }
}
