//
//  BottomActionBarView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 24.12.26.
//

import SwiftUI
import TipKit

struct BottomActionBarView: View {
    @Environment(GameModel.self) private var game
    @Environment(SettingsModel.self) private var settings
    @Binding var interaction: GameInteraction
    let tips: TipGroup
    let cardFrames: [Card.ID: CGRect]
    let noCardsFrame: CGRect
    @Binding var drag: HintDrag?
    let onDrop: (Note.ExplicitHint, CGPoint, CGRect) -> Void
    @GestureState private var touching = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hintError: (id: UUID, message: String)?
    @State private var confirmations = 0

    var body: some View {
        HStack {
            ForEach(Note.Suit.allCases, id: \.self) { suit in
                if suit.canBeHintedDirectly {
                    optionalHintButton(hint: .suit(suit))
                }
            }

            Spacer()

            playCardButton
                .opacity(drag == nil ? 1 : 0)
                .animation(.easeOut(duration: 0.15), value: drag != nil)

            Spacer()

            ForEach(Note.Rank.allCases, id: \.self) { rank in
                optionalHintButton(hint: .rank(rank))
            }
        }
        .overlay {
            // Disable the whole layer immediately, including a button still fading out.
            ZStack { optionalConfirmButton }
                .allowsHitTesting(interaction.selection != nil)
        }
        .padding(.vertical, 6)
        .background {
            if interaction.selection != nil {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { interaction = .idle }
                    .accessibilityHidden(true)
            }
        }
        .gameToolbarStyle()
        .overlay(alignment: .top) {
            hintErrorMessage
                .alignmentGuide(.top) { $0[.bottom] + 4 }
                .allowsHitTesting(false)
        }
        .onChange(of: interaction.selection?.selected) { hintError = nil }
        .onChange(of: interaction.selection?.addNegativeHints) { hintError = nil }
        .sensoryFeedback(.impact(weight: .medium), trigger: confirmations)
        .onChange(of: touching) { _, down in
            // SwiftUI resets gesture state even when the system cancels without onEnded.
            if !down { drag = nil }
        }
        .onChange(of: interaction.isIdle) { _, idle in
            if !idle { drag = nil }
        }
        .onDisappear { drag = nil }
    }

    private var hintErrorMessage: some View {
        let message = hintError?.message ?? ""
        return Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.subheadline.bold())
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(red: 0.65, green: 0.12, blue: 0.12), in: Capsule())
            .fixedSize(horizontal: false, vertical: true)
            .opacity(hintError == nil ? 0 : 1)
            .keyframeAnimator(initialValue: CGFloat.zero, trigger: hintError?.id) { content, offset in
                content.offset(x: reduceMotion ? 0 : offset)
            } keyframes: { _ in
                CubicKeyframe(-8, duration: 0.06)
                CubicKeyframe(8, duration: 0.08)
                CubicKeyframe(-5, duration: 0.08)
                CubicKeyframe(5, duration: 0.08)
                CubicKeyframe(0, duration: 0.06)
            }
            .task(id: hintError?.id) {
                guard hintError != nil else { return }
                AccessibilityNotification.Announcement(message).post()
                do { try await Task.sleep(for: .seconds(3)) } catch { return }
                hintError = nil
            }
    }

    private func submit(_ selection: HintSelection, cards: Set<Card.ID>) -> Bool {
        let result = game.receiveHint(selection.hint, cardIDs: cards, touchCards: selection.marksCards,
                                        addNegativeHints: selection.addNegativeHints, rules: settings.gameRules)
        guard case .failure(let failure) = result else {
            hintError = nil
            return true
        }

        func position(_ slot: Int) -> Int {
            settings.cardOrderSetting == .chopRight ? game.hand.count - slot : slot + 1
        }

        let message: String
        switch failure {
        case .invalidSelection:
            message = String(localized: "Select a card before giving this hint.")
        case .noRank(let slot):
            if case .rank(let rank) = selection.hint {
                message = cards.contains(game.hand[slot].id)
                    ? String(localized: "Card \(position(slot)) from the left can’t be a \(rank.description).")
                    : String(localized: "Card \(position(slot)) from the left must be a \(rank.description). Include it in the hint.")
            } else {
                message = String(localized: "Card \(position(slot)) from the left has no possible rank left.")
            }
        case .noSuit(let slot):
            if case .suit(let suit) = selection.hint {
                let color = String(describing: suit)
                message = cards.contains(game.hand[slot].id)
                    ? String(localized: "Card \(position(slot)) from the left can’t match \(color).")
                    : String(localized: "Card \(position(slot)) from the left must match \(color). Include it in the hint.")
            } else {
                message = String(localized: "Card \(position(slot)) from the left has no possible suit left.")
            }
        }
        hintError = (UUID(), message)
        return false
    }

    @ViewBuilder private func optionalHintButton(hint: Note.ExplicitHint) -> some View {
        if interaction.selection == nil || interaction.selection?.hint == hint {
            let isSelected = Binding(
                get: { interaction.selection?.hint == hint },
                set: { enabled in
                    if enabled && interaction.isIdle {
                        interaction = .hinting(HintSelection(
                            hint: hint, hand: game.hand, rules: settings.gameRules
                        ))
                    } else if !enabled && interaction.selection?.hint == hint {
                        interaction = .idle
                    }
                }
            )
            Toggle(isOn: isSelected) {
                HintSymbol(hint: hint)
            }
            .accessibilityIdentifier("hint.\(hint.description)")
            .toggleStyle(ButtonToggleStyle())
            .accessibilityHint(isSelected.wrappedValue ? "Cancel hint" : "Tap to select cards or drag onto a card")
            .overlay(alignment: .topTrailing) {
                if isSelected.wrappedValue {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Color(.Theme.buttonText), Color(.Theme.primaryText))
                        .background(Color(.Theme.background), in: Circle())
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
            .allowsHitTesting(false)
            .overlay {
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(quickHint(hint, isSelected: isSelected))
                    .accessibilityHidden(true)
            }
            .opacity(drag == nil ? 1 : 0)
            .animation(.easeOut(duration: 0.15), value: drag != nil)
            .disabled(interaction.isPlaying)
            .opacity(interaction.isPlaying ? 0 : 1)
            .accessibilityHidden(interaction.isPlaying)
            .popoverTip(
                hint == .suit(.green) && interaction.isIdle && drag == nil && !game.handCardIDs.isEmpty
                    ? tips.currentTip as? ReceiveHintTip : nil,
                arrowEdge: .bottom
            )
            .popoverTip(
                hint == .rank(.one) && interaction.isIdle && drag == nil && !game.handCardIDs.isEmpty
                    ? tips.currentTip as? QuickHintTip : nil,
                arrowEdge: .bottom
            )
        }
    }

    private func quickHint(_ hint: Note.ExplicitHint, isSelected: Binding<Bool>) -> some Gesture {
        // A small movement threshold filters tap jitter without a hold timer.
        DragGesture(minimumDistance: 4, coordinateSpace: .global)
            .updating($touching) { _, down, _ in down = true }
            .onChanged { value in
                guard interaction.isIdle else { return }
                let selection = drag?.selection ?? HintSelection(hint: hint, hand: game.hand, rules: settings.gameRules)
                guard selection.hint == hint else { return }
                drag = HintDrag(selection: selection, location: value.location,
                                destination: destination(at: value.location, for: selection))
            }
            .onEnded { value in
                defer { drag = nil }
                guard interaction.isIdle else { return }
                let selection = HintSelection(hint: hint, hand: game.hand, rules: settings.gameRules)
                guard let destination = destination(at: value.location, for: selection) else { return }
                switch destination {
                case .card(let id):
                    guard let frame = cardFrames[id] else { return }
                    guard submit(selection, cards: selection.quickHintCards(for: id)) else { return }
                    onDrop(hint, value.location, frame)
                case .noCards:
                    guard submit(selection, cards: []) else { return }
                    onDrop(hint, value.location, noCardsFrame)
                }
            }
            .exclusively(before: TapGesture().onEnded {
                isSelected.wrappedValue.toggle()
            })
    }

    private func destination(at point: CGPoint, for selection: HintSelection) -> HintDrag.Destination? {
        if selection.required.isEmpty && noCardsFrame.contains(point) { return .noCards }
        guard let id = cardFrames.first(where: {
            selection.allowed.contains($0.key) && $0.value.contains(point)
        })?.key else { return nil }
        return .card(id)
    }

    @ViewBuilder private var optionalConfirmButton: some View {
        if let selection = interaction.selection {
            let count = selection.selected.count
            let title = switch count {
            case 0: selection.addNegativeHints ? "Hint no cards" : "Select a card"
            case 1: "Hint 1 card"
            default: "Hint \(count) cards"
            }
            Button {
                guard interaction.selection === selection else { return }
                guard submit(selection, cards: selection.selected) else { return }
                interaction = .idle
                confirmations += 1
            } label: {
                Label(title, systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Color(.Theme.buttonText))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(count == 0 && !selection.addNegativeHints)
            .accessibilityIdentifier("Confirm hint")
            .transition(.opacity)
            .frame(maxWidth: 240)
        }
    }

    @ViewBuilder private var playCardButton: some View {
        if interaction.selection == nil {
            Toggle(isOn: Binding(
                get: { interaction.isPlaying },
                set: { playing in
                    guard interaction.departingCardID == nil else { return }
                    guard interaction.isPlaying || interaction.isIdle else { return }
                    interaction = playing ? .playing : .idle
                }
            ).animation(GameStyle.transition)) {
                ViewThatFits {
                    Text("Play Card")
                        .fixedSize(horizontal: true, vertical: false)
                    Image(systemName: "chevron.up.square")
                }
            }
            .toggleStyle(.button)
            .accessibilityLabel("Play Card")
            .popoverTip(interaction.isIdle && drag == nil ? tips.currentTip as? PlayACardTip : nil)
        }
    }
}


struct HintSymbol: View {
    let hint: Note.ExplicitHint

    var body: some View {
        switch hint {
        case .rank(let rank):
            Text(rank.description)
                .font(.title)
                .fontWeight(.semibold)
                .frame(width: 30, height: 30)
        case .suit(let suit):
            SuitIcon(suit: suit)
                .frame(width: 30, height: 30)
        }
    }
}
