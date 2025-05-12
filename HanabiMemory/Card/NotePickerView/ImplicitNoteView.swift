//
//  ImplicitNoteView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct ImplicitNoteView: View {
    let ranks: [Note.Rank]
    let suites: [Note.Suite]

    var body: some View {
        HStack {
            ForEach(ranks, id: \.self) {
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
        ImplicitNoteView(ranks: [.one], suites: [.white])
        ImplicitNoteView(ranks: [.three], suites: [.green, .white, .blue])
        ImplicitNoteView(ranks: [.three, .four], suites: [.green])
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
