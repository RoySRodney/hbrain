//
//  ImplicitNotePickerView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct ImplicitNotePickerView: View {
    let rank: Note.Rank
    let suite: Note.Suite

    var body: some View {
        HStack {
            Text(rank.description)
                .font(.headline)
                .fontWeight(.semibold)

            suite.icon
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 20)
        }
        .padding()
        .background(suite.color, in: Capsule())
    }
}

#Preview {
    VStack {
        ImplicitNotePickerView(rank: .one, suite: .white)
        ImplicitNotePickerView(rank: .three, suite: .green)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
