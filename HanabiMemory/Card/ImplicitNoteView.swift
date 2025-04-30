//
//  ImplicitNoteView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct ImplicitNoteView: View {
    let numbers: [Note.Number]
    let suites: [Note.Suite]

    var body: some View {
        HStack {
            ForEach(numbers, id: \.self) {
                Text($0.description)
                    .font(.caption)
                    .fontWeight(.semibold)
            }

            Spacer()

            ForEach(suites, id: \.self) {
                $0
                    .icon
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 20)
            }

        }
        .padding(8)
        .background {
            RoundedRectangle(cornerRadius: 8)
                .foregroundStyle(suites.first?.color ?? .clear)
        }

    }
}

#Preview {
    VStack {
        ImplicitNoteView(numbers: [.one], suites: [.white])
        ImplicitNoteView(numbers: [.three], suites: [.green, .white, .blue])
        ImplicitNoteView(numbers: [.three, .four], suites: [.green])
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
