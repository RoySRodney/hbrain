//
//  Hints+Presentation.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import Foundation
import SwiftUI

protocol PresentabelSuite: CaseIterable {
    var color: Color { get }
    var icon: Image { get }
}


extension Note.Suite: PresentabelSuite {
    var color: Color {
        switch self {
        case .green:
                .green
        case .blue:
                .blue
        case .yellow:
                .yellow
        case .white:
                .white
        case .red:
                .red
        case .multi:
                .indigo
        case .black:
                .black
        }
    }

    var icon: Image {
        switch self {
        case .green:
            Image(.Suites.green)
        case .blue:
            Image(.Suites.blue)
        case .yellow:
            Image(.Suites.yellow)
        case .white:
            Image(.Suites.white)
        case .red:
            Image(.Suites.red)
        case .multi:
            Image(.Suites.multi)
        case .black:
            Image(.Suites.black)
        }
    }
}


#Preview {
    HStack {
        ForEach(Note.Suite.allCases, id: \.self) {
            $0.icon
                .resizable()
                .scaledToFit()
                .padding()
                .background($0.color, in: Circle())
                .overlay {
                    Circle()
                        .stroke()
                }
        }
    }
}
