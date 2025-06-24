//
//  NoteModifier.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 24.06.25.
//

import Foundation

enum NoteModifier: String {
    case negation

    var label: String {
        self.rawValue.capitalized
    }
}
