//
//  TiltSetting.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//


import SwiftUI

extension SettingsModel {
    enum TiltSetting: Hashable, CaseIterable {
        case alwaysVisible, tiltHidesAll, selectionButtonVisible

        var title: String {
            switch self {
            case .alwaysVisible:
                "Notes always visible"
            case .tiltHidesAll:
                "Tilt hides notes & selection"
            case .selectionButtonVisible:
                "Tilt hides notes only"
            }
        }

        var systemImageName: String {
            switch self {
            case .alwaysVisible:
                "eye.fill"
            case .tiltHidesAll:
                "eye.slash.fill"
            case .selectionButtonVisible:
                "eye.trianglebadge.exclamationmark.fill"
            }
        }
    }

    enum CardOrderSetting: Hashable, CaseIterable {
        case chopRight
        case chopLeft

        var title: String {
            switch self {
            case .chopRight:
                "Chop right, draw left"
            case .chopLeft:
                "Chop left, draw right"
            }
        }

        var systemImageName: String {
            switch self {
            case .chopRight:
                "inset.filled.trailinghalf.arrow.trailing.rectangle"
            case .chopLeft:
                "inset.filled.leadinghalf.arrow.leading.rectangle"
            }
        }
    }

    typealias ChopSetting = Bool
    typealias MultiSetting = Bool
    typealias BlackSetting = Bool
    typealias MarkStartingHandSetting = Bool
}
