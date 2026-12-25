import Foundation

enum GameAction: Hashable, Codable, CustomStringConvertible {
    case started(handSize: Int)
    case played(slot: Int)
    case gaveHint
    case receivedHint(Note.ExplicitHint, slots: [Int], marksCards: Bool)
    case editedNotes(slot: Int)
    case changedChop(slot: Int, moved: Bool)

    var description: String {
        switch self {
        case .started: return "Started game."
        case .played(let slot): return "Played card in slot \(slot) (from left)"
        case .gaveHint: return "Gave hint"
        case .receivedHint(let hint, let slots, _):
            switch slots.count {
            case 0: return "\(hint.description) touching no cards."
            case 1: return "\(hint.description) touching card in slot \(slots[0]) (from left)"
            default:
                let list = slots.map(String.init).joined(separator: ", ")
                return "\(hint.description) touching cards in slots \(list) (from left)"
            }
        case .editedNotes(let slot): return "Note for card slot \(slot) (from left)"
        case .changedChop(let slot, let moved):
            return "\(moved ? "Chop moved" : "Undid chop move") card slot \(slot) (from left)"
        }
    }
}
