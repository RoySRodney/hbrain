/// Live variant rules. Hand size is fixed by the opening hand in game history.
struct GameRules: Equatable, Codable {
    var isMulticolorEnabled = true
    var isBlackSuitEnabled = false

    func includes(_ suit: Note.Suite) -> Bool {
        switch suit {
        case .multi: isMulticolorEnabled
        case .black: isBlackSuitEnabled
        default: true
        }
    }
}
