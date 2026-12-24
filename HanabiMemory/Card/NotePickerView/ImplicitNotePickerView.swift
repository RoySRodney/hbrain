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

    let modifier: NoteModifier?
    let condition: NoteCondition?

    let rank: Note.Rank
    let suite: Note.Suite

    @Binding var notes: [Note]

    var body: some View {
        Button {
            if isSelected {
                removeNote()
            } else {
                addNote()
            }
        } label: {
            HStack {
                Text(rank.description)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundStyle(suite.color == .black ? .white : .black)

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
        .tint(Color(.Theme.primaryText))
        .overlay {
            Image(systemName: "xmark")
                .resizable()
                .scaledToFill()
                .opacity(modifier == .negation ? 0.2 : 0)
        }
        .clipShape(Capsule())
    }

    private var isSelected: Bool {
        notes.contains {
            matchesNote($0)
        }
    }
    
    private func removeNote() {
        notes.removeAll {
            matchesNote($0)
        }
    }

    private func addNote() {
        notes.append(
            Note(
                round: 0, // TODO: Round of implicit notes? Remove or fix
                hint: .implicit(suite, rank, modifier, condition)
            )
        )
    }

    private func matchesNote(_ note: Note) -> Bool {
        if case .implicit(suite, rank, modifier, condition) = note.hint {
            return true
        }
        return false
    }
}

#Preview {
    @Previewable @State var notes: [Note] = [.init(
        round: 0,
        hint: .implicit(.white, .one, nil, nil)
    )]

    VStack {
        ImplicitNotePickerView(modifier: nil, condition: nil, rank: .one, suite: .white, notes: $notes)
        ImplicitNotePickerView(modifier: .negation, condition: .finesse, rank: .three, suite: .green, notes: $notes)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
