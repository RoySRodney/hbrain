//
//  ImplicitNotePickerView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//

import SwiftUI

struct ImplicitNotePickerView: View {

    let modifier: NoteModifier?
    let condition: NoteCondition?

    let rank: Note.Rank
    let suit: Note.Suit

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
                    .foregroundStyle(suit.color == .black ? .white : .black)

                SuitIcon(suit: suit)
                    .frame(maxHeight: 20)
            }
            .padding()
            .background(suit.color, in: Capsule())
            .overlay {
                if isSelected {
                    Capsule()
                        .stroke(Color.black)
                        .modifier(TiltVisibility(.selection))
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
        .accessibilityIdentifier("note.\(suit.rawValue).\(rank.rawValue)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
                hint: .implicit(suit, rank, modifier, condition)
            )
        )
    }

    private func matchesNote(_ note: Note) -> Bool {
        if case .implicit(suit, rank, modifier, condition) = note.hint {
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
        ImplicitNotePickerView(modifier: nil, condition: nil, rank: .one, suit: .white, notes: $notes)
        ImplicitNotePickerView(modifier: .negation, condition: .finesse, rank: .three, suit: .green, notes: $notes)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
    .environment(SettingsModel(defaults: nil))
    .environment(TiltObserver())
}
