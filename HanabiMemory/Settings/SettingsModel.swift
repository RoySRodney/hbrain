import Foundation
import Observation

@Observable
final class SettingsModel {
    var needsMotion: Bool {
        tiltSetting != .alwaysVisible || chopSetting == .tiltHidden
    }

    enum SuitIconStyle: String {
        case original, fireworks
    }

    // Raw values are the original preferences keys.
    private enum Key: String {
        case suitIconStyle, cardOrderSetting, tiltSetting, chopSetting
        case multiSetting, blackSetting, markStartingHandSetting, isShowingHistory
    }

    private let defaults: UserDefaults?

    /// Passing nil keeps previews and transient sessions entirely in memory.
    init(defaults: UserDefaults? = .standard) {
        self.defaults = defaults

        func read<T: RawRepresentable>(_ key: Key, _ fallback: T) -> T where T.RawValue == String {
            guard let raw = defaults?.string(forKey: key.rawValue) else { return fallback }
            return T(rawValue: raw) ?? fallback
        }

        func flag(_ key: Key, _ fallback: Bool) -> Bool {
            defaults?.object(forKey: key.rawValue) as? Bool ?? fallback
        }

        suitIconStyle = read(.suitIconStyle, .original)
        cardOrderSetting = read(.cardOrderSetting, .chopRight)
        tiltSetting = read(.tiltSetting, .tiltHidesAll)
        chopSetting = read(.chopSetting, .enabled)
        let rules = GameRules()
        gameRules = GameRules(
            isMulticolorEnabled: flag(.multiSetting, rules.isMulticolorEnabled),
            isBlackSuitEnabled: flag(.blackSetting, rules.isBlackSuitEnabled)
        )
        markStartingHandSetting = flag(.markStartingHandSetting, true)
        isShowingHistory = flag(.isShowingHistory, false)
    }

    private func persist(_ value: Any, _ key: Key) {
        defaults?.set(value, forKey: key.rawValue)
    }

    var suitIconStyle: SuitIconStyle {
        didSet { persist(suitIconStyle.rawValue, .suitIconStyle) }
    }
    var cardOrderSetting: CardOrderSetting {
        didSet { persist(cardOrderSetting.rawValue, .cardOrderSetting) }
    }
    var tiltSetting: TiltSetting {
        didSet { persist(tiltSetting.rawValue, .tiltSetting) }
    }
    var chopSetting: ChopSetting {
        didSet { persist(chopSetting.rawValue, .chopSetting) }
    }
    var gameRules: GameRules {
        didSet {
            persist(gameRules.isMulticolorEnabled, .multiSetting)
            persist(gameRules.isBlackSuitEnabled, .blackSetting)
        }
    }
    var markStartingHandSetting: Bool {
        didSet { persist(markStartingHandSetting, .markStartingHandSetting) }
    }
    var isShowingHistory: Bool {
        didSet { persist(isShowingHistory, .isShowingHistory) }
    }

    func reset() {
        let initial = SettingsModel(defaults: nil)
        suitIconStyle = initial.suitIconStyle
        cardOrderSetting = initial.cardOrderSetting
        tiltSetting = initial.tiltSetting
        chopSetting = initial.chopSetting
        gameRules = initial.gameRules
        markStartingHandSetting = initial.markStartingHandSetting
        isShowingHistory = initial.isShowingHistory
    }
}
