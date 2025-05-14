//
//  ImplicitNotePickerView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

private class NoteVisibilityViewModel: ObservableObject {
    init() {
        TiltObserver.shared.tiltOpacity
            .receive(on: DispatchQueue.main)
            .map { opacity in
                switch SettingsModel.shared.tiltSetting {
                case .alwaysVisible, .selectionButtonVisible:
                    1
                case .tiltHidesAll:
                    opacity
                }
            }
            .assign(to: &$opacity)
    }

    @Published var opacity: CGFloat = 0
}

struct ImplicitNotePickerView: View {
    @StateObject private var visibilityViewModel = NoteVisibilityViewModel()
    
    let rank: Note.Rank
    let suite: Note.Suite

    @Binding var notes: [Note]

    var body: some View {
        Button {
            if isSelected {
                removeNote(suite, rank)
            } else {
                addNote(suite, rank)
            }
        } label: {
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
            .overlay {
                if isSelected {
                    Capsule()
                        .stroke(Color.black)
                        .opacity(visibilityViewModel.opacity)
                }
            }

        }
        .tint(.black)
    }

    private var isSelected: Bool {
        notes.contains { note in
            switch note.hint {
            case .implicit(suite, rank):
                true
            default:
                false
            }
        }
    }
    
    private func removeNote(_ suite: Note.Suite, _ rank: Note.Rank) {
        notes.removeAll(where: { note in
            if case .implicit(suite, rank) = note.hint {
                true
            } else {
                false
            }
        })
    }

    private func addNote(_ suite: Note.Suite, _ rank: Note.Rank) {
        notes.append(
            Note(
                round: 0,
                touchedWhileChop: false,
                hint: .implicit(suite, rank)
            )
        )
    }
}

#Preview {
    @Previewable @State var notes: [Note] = [.init(
        round: 0,
        touchedWhileChop: false,
        hint: .implicit(.white, .one)
    )]

    VStack {
        ImplicitNotePickerView(rank: .one, suite: .white, notes: $notes)
        ImplicitNotePickerView(rank: .three, suite: .green, notes: $notes)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
