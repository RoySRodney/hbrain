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

    var suitIconStyle: SuitIconStyle = .original

    var cardOrderSetting: CardOrderSetting = .chopRight
    var tiltSetting: TiltSetting = .tiltHidesAll
    var chopSetting: ChopSetting = .enabled
    var multiSetting: MultiSetting = true
    var blackSetting: BlackSetting = false
    var markStartingHandSetting: MarkStartingHandSetting = true
    var isShowingHistory = false
}
