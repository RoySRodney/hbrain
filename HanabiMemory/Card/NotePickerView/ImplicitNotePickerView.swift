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

    enum Modifier {
        case negative
    }

    let modifier: Modifier?
    let rank: Note.Rank
    let suite: Note.Suite

    @Binding var notes: [Note]

    var body: some View {
        Button {
            if isSelected {
                removeNote(modifier, suite, rank)
            } else {
                addNote(modifier, suite, rank)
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
        .overlay {
            Image(systemName: "xmark")
                .resizable()
                .scaledToFill()
                .opacity(modifier == .negative ? 0.2 : 0)
        }
        .clipShape(Capsule())
    }

    private var isSelected: Bool {
        notes.contains { note in
            switch note.hint {
            case .implicit(suite, rank):
                modifier == nil
            case .negativeImplicit(suite, rank):
                modifier == .negative
            default:
                false
            }
        }
    }
    
    private func removeNote(_ modifier: Modifier?, _ suite: Note.Suite, _ rank: Note.Rank) {
        notes.removeAll(where: { note in
            switch note.hint {
            case .implicit(suite, rank):
                modifier == nil
            case .negativeImplicit(suite, rank):
                modifier == .negative
            default:
                false
            }
        })
    }

    private func addNote(_ modifier: Modifier?, _ suite: Note.Suite, _ rank: Note.Rank) {
        notes.append(
            Note(
                round: 0,
                hint: {
                    switch modifier {
                    case .negative:
                            .negativeImplicit(suite, rank)
                    case nil:
                            .implicit(suite, rank)
                    }
                }()
            )
        )
    }
}

#Preview {
    @Previewable @State var notes: [Note] = [.init(
        round: 0,
        hint: .implicit(.white, .one)
    )]

    VStack {
        ImplicitNotePickerView(modifier: nil, rank: .one, suite: .white, notes: $notes)
        ImplicitNotePickerView(modifier: .negative, rank: .three, suite: .green, notes: $notes)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(.secondary)
}
