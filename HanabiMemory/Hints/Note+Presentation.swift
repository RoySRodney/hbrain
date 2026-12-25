//
//  Hints+Presentation.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct SuitIcon: View {
    @Environment(SettingsModel.self) private var settings
    let suit: Note.Suite

    var body: some View {
        suit.icon(style: settings.suitIconStyle)
            .resizable()
            .scaledToFit()
    }
}

extension Note.Suite {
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

    fileprivate func icon(style: SettingsModel.SuitIconStyle) -> Image {
        if style == .fireworks {
            switch self {
            case .red: return Image(.Suites.dragonfly)
            case .yellow: return Image(.Suites.blossom)
            case .green: return Image(.Suites.fan)
            case .blue: return Image(.Suites.star)
            case .white: return Image(.Suites.cloud)
            case .multi, .black: break
            }
        }

        return switch self {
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
            SuitIcon(suit: $0)
                .padding()
                .background($0.color, in: Circle())
                .overlay {
                    Circle()
                        .stroke()
                }
        }
    }
    .environment(SettingsModel(defaults: nil))
}
