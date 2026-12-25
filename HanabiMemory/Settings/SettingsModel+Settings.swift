//
//  TiltSetting.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//


import SwiftUI

extension SettingsModel {
    enum ChopSetting: String, Hashable, CaseIterable {
        case enabled, tiltHidden, disabled
        var title: String {
            switch self {
            case .enabled:
                "Chop always visible."
            case .tiltHidden:
                "Tilt hides chop."
            case .disabled:
                "Chop disabled."
            }
        }

        var systemImageName: String {
            switch self {
            case .enabled:
                "eye.fill"
            case .tiltHidden:
                "eye.slash.fill"
            case .disabled:
                "xmark.rectangle.portrait"
            }
        }

        var isEnabled: Bool {
            switch self {
            case .enabled, .tiltHidden:
                true
            case .disabled:
                false
            }
        }
    }

    enum TiltSetting: String, Hashable, CaseIterable {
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

    enum CardOrderSetting: String, Hashable, CaseIterable {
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

    typealias MultiSetting = Bool
    typealias BlackSetting = Bool
    typealias MarkStartingHandSetting = Bool
}
