//
//  ImplicitNotePickerView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct ImplicitNotePickerView: View {
    let number: Note.Number
    let suite: Note.Suite

    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .aspectRatio(0.707, contentMode: .fit)
            .foregroundStyle(suite.color)
            .overlay {
                VStack {
                    Text(number.description)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Spacer()

                    suite.icon
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 20)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                }
                .padding()
            }
            .frame(
                minWidth: 30,
                idealWidth: 60,
                maxWidth: 80,
                minHeight: 50,
                idealHeight: 90,
                maxHeight: 120
            )
    }
}

#Preview {
    VStack {
        ImplicitNotePickerView(number: .one, suite: .white)
        ImplicitNotePickerView(number: .three, suite: .green)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
