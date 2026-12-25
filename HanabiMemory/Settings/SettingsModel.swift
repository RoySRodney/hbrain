//
//  SettingsModel.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//

import SwiftUI

@Observable
class SettingsModel {
    public static var shared: SettingsModel = .init()

    private init() {}

    enum SuitIconStyle: String {
        case original, fireworks
    }

    var suitIconStyle: SuitIconStyle = SuitIconStyle(rawValue: UserDefaults.standard.string(forKey: "suitIconStyle") ?? "") ?? .original {
        didSet { UserDefaults.standard.set(suitIconStyle.rawValue, forKey: "suitIconStyle") }
    }


    var cardOrderSetting: CardOrderSetting = CardOrderSetting(rawValue: UserDefaults.standard.string(forKey: "cardOrderSetting") ?? "") ?? .chopRight {
        didSet { UserDefaults.standard.set(cardOrderSetting.rawValue, forKey: "cardOrderSetting") }
    }

    var tiltSetting: TiltSetting = TiltSetting(rawValue: UserDefaults.standard.string(forKey: "tiltSetting") ?? "") ?? .tiltHidesAll {
        didSet { UserDefaults.standard.set(tiltSetting.rawValue, forKey: "tiltSetting") }
    }

    var chopSetting: ChopSetting = ChopSetting(rawValue: UserDefaults.standard.string(forKey: "chopSetting") ?? "") ?? .enabled {
        didSet { UserDefaults.standard.set(chopSetting.rawValue, forKey: "chopSetting") }
    }

    var multiSetting: MultiSetting = UserDefaults.standard.object(forKey: "multiSetting") as? Bool ?? true {
        didSet { UserDefaults.standard.set(multiSetting, forKey: "multiSetting") }
    }

    var blackSetting: BlackSetting = UserDefaults.standard.object(forKey: "blackSetting") as? Bool ?? false {
        didSet { UserDefaults.standard.set(blackSetting, forKey: "blackSetting") }
    }

    var markStartingHandSetting: MarkStartingHandSetting = UserDefaults.standard.object(forKey: "markStartingHandSetting") as? Bool ?? true {
        didSet { UserDefaults.standard.set(markStartingHandSetting, forKey: "markStartingHandSetting") }
    }

    var isShowingHistory: Bool = UserDefaults.standard.object(forKey: "isShowingHistory") as? Bool ?? false {
        didSet { UserDefaults.standard.set(isShowingHistory, forKey: "isShowingHistory") }
    }

}
