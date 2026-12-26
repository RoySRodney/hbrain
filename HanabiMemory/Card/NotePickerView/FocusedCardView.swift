//
//  FocusedCardView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 06.05.25.
//

import SwiftUI
import TipKit

struct FocusedCardView: View {
    @Environment(SettingsModel.self) var settingsModel: SettingsModel

    let gameViewNamespace: Namespace.ID
    let onDismiss: (Card) -> Void

    @State var focusCard: Card
    @State private var isDismissing = false
    @GestureState(resetTransaction: Transaction(animation: .spring))
    private var dragOffset: CGSize?


    @State private var tips = TipGroup {
        CardFocusTip()
        ExitCardFocusTip()
    }

    var body: some View {
        let fadingOpacityOnDrag = isDismissing ? 0 : max(
            0,
            1 - (abs((dragOffset ?? .zero).width) + abs((dragOffset ?? .zero).height))  / 100
        )
        HStack {
            notesSelection
                .padding(.trailing, 8)
                .popoverTip(tips.currentTip as? CardFocusTip, arrowEdge: .leading)
                .opacity(fadingOpacityOnDrag)

            CardView(card: focusCard)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("focusedCard.\(focusCard.id)")
                .shadow(radius: dragOffset == nil ? 0 : 12)
                .matchedGeometryEffect(id: focusCard.id, in: gameViewNamespace)
                .scaleEffect(dragOffset == nil ? 1 : 0.9)
                .offset(dragOffset ?? .zero)
                .rotation3DEffect(
                    .degrees(Double((dragOffset?.width ?? 0) / 10)),
                    axis: (x: 0, y: 1, z: 0)
                )
                .rotation3DEffect(
                    .degrees(-Double((dragOffset?.height ?? 0).clamped(in: -5..<20) / 10)),
                    axis: (x: 1, y: 0, z: 0)
                )
                .animation(.snappy, value: dragOffset != nil)
                .onTapGesture {
                    onDismiss(focusCard)
                }
                .simultaneousGesture(dismissDrag)
        }
        .safeAreaInset(edge: .bottom) {
            toolbar
                .padding(.horizontal)
                .padding(.vertical, 4)
                .background(Color(.Theme.background), in: Capsule())
                .frame(maxWidth: .infinity, alignment: .center)
                .animation(.default, value: noteCondition)
                .opacity(fadingOpacityOnDrag)
        }
        .background {
            Color.clear
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .onTapGesture {
                    onDismiss(focusCard)
                }
        }
    }

    private var dismissDrag: some Gesture {
        LongPressGesture(minimumDuration: 0.0)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .global))
            .updating($dragOffset) { phase, offset, _ in
                if case .second(true, let drag) = phase {
                    if let drag {
                        offset = CGSize(
                            width: drag.translation.width.softClamped(in: -200..<20),
                            height: drag.translation.height.softClamped(in: -20..<50)
                        )
                    } else {
                        offset = .zero
                    }
                }
            }
            .onEnded { phase in
                guard case .second(true, let drag?) = phase else { return }
                if hypot(drag.translation.width, drag.translation.height) >= 60 {
                    isDismissing = true
                    onDismiss(focusCard)
                }
            }
    }

    @State private var noteModifier: NoteModifier? = nil
    @State private var noteCondition: NoteCondition?

    @ViewBuilder private var notesSelection: some View {
        let knowledge = CardKnowledge(notes: focusCard.notes)
        let ranks = knowledge.orderedRanks
        ScrollView {
            HStack {
                ForEach(knowledge.possibleSuits(using: settingsModel.gameRules), id: \.self) { suit in
                    VStack {
                        ForEach(ranks, id: \.self) { rank in
                            ImplicitNotePickerView(
                                modifier: noteModifier, condition: noteCondition,
                                rank: rank, suit: suit, notes: $focusCard.notes
                            )
                        }
                    }
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
        }
        .padding(8)
        .background(Color(.Theme.background).opacity(0.94), in: RoundedRectangle(cornerRadius: 16))
    }

    @State private var isPresentingRemoveAllConfirmationDialog = false

    @ViewBuilder private var toolbar: some View {
        HStack {
            Button {
                onDismiss(focusCard)
            } label: {
                Text("Close")
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Color(.Theme.primaryButtonBackground).opacity(0.15), in: Capsule())
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("close.\(focusCard.id)")
            .popoverTip(tips.currentTip as? ExitCardFocusTip, arrowEdge: .bottom)

            Picker("Condition", selection: $noteCondition) {
                ForEach(NoteCondition.allCases, id: \.rawValue) {
                    Text($0.label)
                        .tag($0)
                }
                Text("No condition")
                    .tag(NoteCondition?.none)
            }
            .pickerStyle(.menu)
            .fixedSize()

            Picker("", selection: $noteModifier) {
                Text(NoteModifier.negation.label)
                    .tag(NoteModifier.negation)

                Text("Simple")
                    .tag(NoteModifier?.none)
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .padding(.horizontal)

            Button("Remove all", systemImage: "trash") {
                isPresentingRemoveAllConfirmationDialog.toggle()
            }
            .buttonStyle(.bordered)
            .confirmationDialog(
                "Remove all notes?",
                isPresented: $isPresentingRemoveAllConfirmationDialog,
                titleVisibility: .visible
            ) {
                Button("Yes", role: .destructive) {
                    self.focusCard.notes.removeAll(where: {
                        switch $0.hint {
                        case .implicit:
                            true
                        default:
                            false
                        }
                    })
                }
            }
        }
    }
}

#Preview(traits: .landscapeRight) {
    @State @Previewable var focusCard = Card(id: 0)
    @State @Previewable var settingsModel = SettingsModel(defaults: nil)

    FocusedCardView(
        gameViewNamespace: Namespace().wrappedValue.self,
        onDismiss: { _ in },
        focusCard: focusCard
    )
    .padding()
    .background(Color.secondary)
    .tint(.black)
    .environment(settingsModel)
    .environment(TiltObserver())
    .onAppear {
        settingsModel.tiltSetting = .alwaysVisible
    }
}
