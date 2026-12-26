import SwiftUI
import TipKit

struct HistoryRound {
    let number: Int
    var steps: [GameModel.RoundState]

    static func group(_ history: GameModel.GameHistory) -> [Self] {
        var rounds: [Self] = []
        for state in history {
            // A turn-ending snapshot doubles as the next opening hand.
            if !rounds.isEmpty {
                rounds[rounds.count - 1].steps.append(state)
            }
            if rounds.last?.number != state.currentRound {
                rounds.append(Self(number: state.currentRound, steps: [state]))
            }
        }
        return rounds
    }

    func detail(at index: Int, newestFirst: Bool) -> (title: String, summary: String, ids: Set<Card.ID>) {
        guard index > 0 else { return ("Start", "Start of round \(number)", []) }
        let state = steps[index]
        let previous = steps[index - 1].handCardIDs
        func position(_ slot: Int) -> Int { newestFirst ? slot : previous.count + 1 - slot }
        func ids(_ slots: [Int]) -> Set<Card.ID> {
            Set(slots.compactMap { slot in
                let offset = previous.count - slot
                return previous.indices.contains(offset) ? previous[offset] : nil
            })
        }
        switch state.lastAction {
        case .started:
            return ("Start", "Game started", [])
        case .gaveHint:
            return ("Gave hint", "You gave a hint", [])
        case .played(let slot):
            return ("Play", "Played card \(position(slot)) · Drew a new card",
                    Set(state.handCardIDs).subtracting(previous))
        case .editedNotes(let slot):
            return ("Edit", "Edited notes on card \(position(slot))", ids([slot]))
        case .changedChop(let slot, let moved):
            let verb = moved ? "Moved chop" : "Undid chop move"
            return ("Chop", "\(verb) on card \(position(slot))", ids([slot]))
        case .receivedHint(let hint, let slots, let marks):
            let positions = slots.map(position).sorted().map(String.init).joined(separator: ", ")
            let cards = slots.isEmpty ? "No matches" : (slots.count == 1 ? "Card " : "Cards ") + positions
            let suffix = marks || slots.isEmpty ? "" : " · Unmarked"
            return (hint.description, "\(hint.description) · \(cards)\(suffix)", ids(slots))
        }
    }
}

struct HistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SettingsModel.self) private var settings
    private let rounds: [HistoryRound]
    @State private var selectedRound: Int
    @State private var step = 0

    init(history: GameModel.GameHistory) {
        rounds = HistoryRound.group(history)
        _selectedRound = State(initialValue: max(0, rounds.count - 1))
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Label("History", systemImage: "clock.arrow.circlepath")
                Spacer()
                if !rounds.isEmpty {
                    Text("Round \(rounds[selectedRound].number) of \(rounds.count)")
                        .monospacedDigit()
                }
                Spacer()
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .foregroundStyle(Color(.Theme.buttonText))
            }
            .font(.headline)
            .gameToolbarStyle()

            if rounds.isEmpty {
                ContentUnavailableView("No history", systemImage: "clock")
            } else {
                review(rounds[selectedRound])
            }
        }
        .padding(.horizontal)
        .foregroundStyle(Color(.Theme.primaryText))
        .tint(Color(.Theme.primaryButtonBackground))
        .background {
            Image(.Theme.festivalSky).resizable().scaledToFill().ignoresSafeArea()
        }
        .contentShape(Rectangle())
        .simultaneousGesture(
            DragGesture(minimumDistance: 16).onEnded { drag in
                let delta = drag.translation
                if delta.height > 60, delta.height > abs(delta.width) * 1.3 {
                    dismiss()
                }
            }
        )
    }

    private func moveStep(by direction: Int) {
        let next = step + direction
        let adjacent = selectedRound + direction
        withAnimation(GameStyle.transition) {
            if rounds[selectedRound].steps.indices.contains(next) {
                step = next
            } else if rounds.indices.contains(adjacent) {
                selectedRound = adjacent
                step = direction > 0 ? 0 : rounds[adjacent].steps.count - 1
            }
        }
    }

    private func review(_ round: HistoryRound) -> some View {
        let newestFirst = settings.cardOrderSetting == .chopRight
        let state = round.steps[step]
        let ids = newestFirst ? Array(state.handCardIDs.reversed()) : state.handCardIDs
        let detail = round.detail(at: step, newestFirst: newestFirst)
        return VStack(spacing: 3) {
            HStack(spacing: 12) {
                ForEach(ids, id: \.self) { id in
                    RevealingCard(card: state.cards[id], showHistory: true)
                        .overlay {
                            if detail.ids.contains(id) {
                                GameStyle.cardShape.stroke(Color.accentColor, lineWidth: 3)
                                    .padding(-3)
                                    .overlay(alignment: .topTrailing) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .symbolRenderingMode(.palette)
                                            .foregroundStyle(.white, Color.accentColor)
                                            .offset(x: 6, y: -6)
                                    }
                            }
                        }
                }
            }
            .padding(9)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 16).onEnded { drag in
                    let delta = drag.translation
                    guard abs(delta.width) > 40,
                          abs(delta.width) > abs(delta.height) * 1.3 else { return }
                    moveStep(by: delta.width < 0 ? 1 : -1)
                }
            )
            Text(detail.summary)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 14).padding(.vertical, 4)
                .background(Color(.Theme.background).opacity(0.8), in: Capsule())
            .popoverTip(HistoryNavigationTip(), arrowEdge: .bottom)
            strip(count: round.steps.count, selection: step, isRound: false) { index in
                round.detail(at: index, newestFirst: newestFirst).title
            } select: { step = $0 }
            .id(round.number)
            strip(count: rounds.count, selection: selectedRound, isRound: true) {
                String(rounds[$0].number)
            } select: {
                step = 0
                selectedRound = $0
            }
        }
    }

    private func strip(count: Int, selection: Int, isRound: Bool,
                       title: @escaping (Int) -> String, select: @escaping (Int) -> Void) -> some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(0..<count, id: \.self) { index in
                        let selected = selection == index
                        Button { select(index) } label: {
                            Text(title(index))
                                .font(.subheadline.weight(selected ? .bold : .medium))
                                .monospacedDigit()
                                .padding(.horizontal, isRound ? 6 : 14)
                                .frame(minWidth: 36, minHeight: 34)
                                .foregroundStyle(Color(selected ? .Theme.buttonText : .Theme.primaryText))
                                .background(Color(selected ? .Theme.primaryButtonBackground : .Theme.background)
                                    .opacity(selected ? 1 : 0.75), in: Capsule())
                                .overlay { if selected { Capsule().strokeBorder(lineWidth: 1.5) } }
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(isRound ? "Round \(title(index))" : title(index))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .id(index)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .defaultScrollAnchor(.center, for: .alignment)
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
            .onChange(of: selection) { _, value in
                withAnimation(GameStyle.transition) { proxy.scrollTo(value, anchor: .center) }
            }
        }
        .frame(height: 44)
    }
}
