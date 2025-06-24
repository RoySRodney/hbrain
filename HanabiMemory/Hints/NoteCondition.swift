//
//  NoteCondition.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 24.06.25.
//


import SwiftUI
import TipKit

enum NoteCondition: String, CaseIterable {
    case finesse
    case prompt
    case save
    case play

    var label: String {
        self.rawValue.capitalized
    }
}
