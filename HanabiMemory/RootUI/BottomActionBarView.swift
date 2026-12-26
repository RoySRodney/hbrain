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
    @Binding var drag: HintDrag?
    let onDrop: (Note.ExplicitHint, CGPoint, Card.ID) -> Void
    @GestureState private var touching = false
    @State private var press: HintPress?
    @State private var holdTask: Task<Void, Never>?
    @State private var confirmations = 0

    private static let pickupDelay: TimeInterval = 0.15

    private struct HintPress {
        let start: Date
        let hint: Note.ExplicitHint
        var location: CGPoint
        var cancelled = false
    }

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
        .sensoryFeedback(.impact(weight: .medium), trigger: confirmations)
        .onChange(of: touching) { _, down in
            // SwiftUI resets gesture state even when the system cancels without onEnded.
            if !down { resetPress() }
        }
        .onChange(of: interaction.isIdle) { _, idle in
            if !idle { resetPress() }
        }
        .onDisappear { resetPress() }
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
            .accessibilityHint(isSelected.wrappedValue ? "Cancel hint" : "Select cards or hold to drag")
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
            .scaleEffect(press?.hint == hint && press?.cancelled == false && drag == nil ? 0.94 : 1)
            .opacity(drag == nil ? 1 : 0)
            .animation(.easeOut(duration: 0.15), value: drag != nil)
            .disabled(interaction.isPlaying)
            .opacity(interaction.isPlaying ? 0 : 1)
            .accessibilityHidden(interaction.isPlaying)
        }
    }

    private func quickHint(_ hint: Note.ExplicitHint, isSelected: Binding<Bool>) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($touching) { _, down, _ in down = true }
            .onChanged { value in
                guard interaction.isIdle else { return }
                if press == nil { beginPress(hint, value: value) }
                guard let current = press, current.hint == hint, !current.cancelled else { return }

                if let selection = drag?.selection {
                    updateDrag(selection, at: value.location)
                } else if value.time.timeIntervalSince(current.start) >= Self.pickupDelay {
                    // Input can arrive before the scheduled pickup on a busy main thread.
                    holdTask?.cancel()
                    activate(hint, at: value.location)
                } else if hypot(value.translation.width, value.translation.height) > 10 {
                    // Moving away before pickup cancels both the tap and the hold.
                    press?.cancelled = true
                    holdTask?.cancel()
                } else {
                    press?.location = value.location
                }
            }
            .onEnded { value in
                if isSelected.wrappedValue {
                    if hypot(value.translation.width, value.translation.height) <= 10 {
                        isSelected.wrappedValue = false
                    }
                    return
                }
                guard let press, press.hint == hint else { return }
                defer { resetPress() }
                guard interaction.isIdle, !press.cancelled else { return }
                guard drag != nil || value.time.timeIntervalSince(press.start) >= Self.pickupDelay else {
                    if hypot(value.translation.width, value.translation.height) <= 10 {
                        isSelected.wrappedValue = true
                    }
                    return
                }

                let selection = HintSelection(hint: hint, hand: game.hand, rules: settings.gameRules)
                guard let id = target(at: value.location, for: selection) else { return }
                game.receiveHint(hint, cardIDs: selection.required.union([id]))
                onDrop(hint, value.location, id)
            }
    }

    private func beginPress(_ hint: Note.ExplicitHint, value: DragGesture.Value) {
        let deadline = ContinuousClock.now + .seconds(Self.pickupDelay)
        press = HintPress(start: value.time, hint: hint, location: value.location)
        holdTask = Task { @MainActor in
            do {
                try await Task.sleep(until: deadline, tolerance: .zero)
            } catch {
                return
            }
            guard !Task.isCancelled, interaction.isIdle, let press, !press.cancelled else { return }
            activate(hint, at: press.location)
        }
    }

    private func activate(_ hint: Note.ExplicitHint, at location: CGPoint) {
        let selection = HintSelection(hint: hint, hand: game.hand, rules: settings.gameRules)
        updateDrag(selection, at: location)
    }

    private func updateDrag(_ selection: HintSelection, at location: CGPoint) {
        drag = HintDrag(selection: selection, location: location, target: target(at: location, for: selection))
    }

    private func resetPress() {
        holdTask?.cancel()
        holdTask = nil
        press = nil
        drag = nil
    }

    private func target(at point: CGPoint, for selection: HintSelection) -> Card.ID? {
        cardFrames.first { selection.allowed.contains($0.key) && $0.value.contains(point) }?.key
    }

    @ViewBuilder private var optionalConfirmButton: some View {
        if let selection = interaction.selection {
            let count = selection.selected.count
            let title = switch count {
            case 0: "Hint no cards"
            case 1: "Hint 1 card"
            default: "Hint \(count) cards"
            }
            Button {
                guard interaction.selection === selection else { return }
                interaction = .idle
                game.receiveHint(selection.hint, cardIDs: selection.selected, touchCards: selection.marksCards)
                confirmations += 1
            } label: {
                Label(title, systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(Color(.Theme.buttonText))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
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
            .popoverTip(tips.currentTip as? PlayACardTip)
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
