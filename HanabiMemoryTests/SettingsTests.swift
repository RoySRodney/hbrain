import Foundation
import Testing
@testable import H_Brain

struct SettingsTests {
    @Test func preferencesSurviveReloadAndResetWithoutTouchingOtherKeys() throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set("unknown", forKey: "tiltSetting")
        defaults.set(true, forKey: "unrelated")
        defaults.set(false, forKey: "multiSetting")
        let settings = SettingsModel(defaults: defaults)
        #expect(settings.tiltSetting == .tiltHidesAll)
        #expect(!settings.multiSetting)
        settings.blackSetting = true
        settings.cardOrderSetting = .chopLeft
        let restored = SettingsModel(defaults: defaults)
        #expect(restored.blackSetting)
        #expect(restored.cardOrderSetting == .chopLeft)
        restored.reset()
        let reset = SettingsModel(defaults: defaults)
        #expect(reset.cardOrderSetting == .chopRight)
        #expect(reset.multiSetting && !reset.blackSetting)
        #expect(defaults.bool(forKey: "unrelated"))
    }
}

extension SettingsTests {
    @Test func motionIsOnlyNeededForHiddenContent() {
        let settings = SettingsModel(defaults: nil)
        #expect(settings.needsMotion)
        settings.tiltSetting = .alwaysVisible
        #expect(!settings.needsMotion)
        settings.chopSetting = .tiltHidden
        #expect(settings.needsMotion)
    }
}
