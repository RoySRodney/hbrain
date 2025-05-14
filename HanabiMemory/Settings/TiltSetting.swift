//
//  TiltSetting.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 14.05.25.
//


import SwiftUI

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