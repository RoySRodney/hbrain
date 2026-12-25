import Foundation

struct GameHistoryStore {
    let url: URL

    func load() throws -> GameModel.GameHistory {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let history = try JSONDecoder().decode(GameModel.GameHistory.self, from: Data(contentsOf: url))
        guard history.allSatisfy(\.isValid) else { throw CocoaError(.fileReadCorruptFile) }
        return history
    }

    func save(_ history: GameModel.GameHistory) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true
        )
        try JSONEncoder().encode(history).write(to: url, options: .atomic)
    }
}
