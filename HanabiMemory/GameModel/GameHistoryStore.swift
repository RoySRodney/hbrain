import Foundation
import OSLog

struct GameHistoryStore {
    enum StoreError: Error { case unsupportedVersion(Int) }

    private struct Header: Decodable { let version: Int }
    private struct Archive: Codable {
        let version: Int
        let history: GameModel.GameHistory
    }

    private static let version = 2
    private static let logger = Logger(subsystem: "HanabiMemory", category: "Saves")
    // Also orders a new model's initial read after any outstanding writes from the old model.
    private static let queue = DispatchQueue(label: "HanabiMemory.saves", qos: .utility)

    let url: URL
    private var backup: URL { url.appendingPathExtension("backup") }

    func load() throws -> GameModel.GameHistory {
        try Self.queue.sync {
            let files = FileManager.default
            guard files.fileExists(atPath: url.path) || files.fileExists(atPath: backup.path) else { return [] }
            do {
                return try decode(url)
            } catch let error as StoreError {
                throw error
            } catch {
                Self.logger.error("Primary save unreadable: \(error.localizedDescription)")
                let recovered = try decode(backup)
                Self.logger.notice("Recovered game from backup")
                return recovered
            }
        }
    }

    private func decode(_ source: URL) throws -> GameModel.GameHistory {
        let data = try Data(contentsOf: source)
        let decoder = JSONDecoder()
        let history: GameModel.GameHistory
        if let header = try? decoder.decode(Header.self, from: data) {
            guard header.version == Self.version else { throw StoreError.unsupportedVersion(header.version) }
            history = try decoder.decode(Archive.self, from: data).history
        } else {
            // Version one stored a bare array of snapshots.
            history = try decoder.decode(GameModel.GameHistory.self, from: data)
        }
        guard !history.isEmpty, history.allSatisfy(\.isValid) else { throw CocoaError(.fileReadCorruptFile) }
        return history
    }

    func save(_ history: GameModel.GameHistory) {
        Self.queue.async {
            do {
                try FileManager.default.createDirectory(
                    at: url.deletingLastPathComponent(), withIntermediateDirectories: true
                )
                let data = try JSONEncoder().encode(Archive(version: Self.version, history: history))
                try data.write(to: url, options: .atomic)
                try data.write(to: backup, options: .atomic)
            } catch {
                Self.logger.error("Game save failed: \(error.localizedDescription)")
            }
        }
    }

    func flush() {
        Self.queue.sync {}
    }
}
