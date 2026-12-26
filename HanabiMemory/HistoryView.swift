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
            return ("Play \(position(slot))", "Played card \(position(slot)) from the left · Drew a new card",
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
    @State private var playing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private var atEnd: Bool {
        guard let last = rounds.last else { return true }
        return selectedRound == rounds.count - 1 && step == last.steps.count - 1
    }

    private var playbackControls: some View {
        HStack {
            Button("Restart playback", systemImage: "backward.end.fill") {
                selectedRound = 0
                step = 0
                playing = true
            }
            Button(playing ? "Pause history" : "Play history", systemImage: playing ? "pause.fill" : "play.fill") {
                if atEnd {
                    selectedRound = 0
                    step = 0
                }
                playing.toggle()
            }
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.bordered)
        .disabled(rounds.count == 1 && rounds.first?.steps.count == 1)
    }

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
                if !rounds.isEmpty { playbackControls }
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
        .task(id: playing) {
            guard playing else { return }
            while !atEnd {
                do { try await Task.sleep(for: .seconds(1.6)) } catch { return }
                guard playing, !Task.isCancelled else { return }
                moveStep(by: 1)
            }
            playing = false
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { playing = false }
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
        withAnimation(reduceMotion ? nil : GameStyle.transition) {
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
        let detail = round.detail(at: step, newestFirst: newestFirst)
        // The next round starts with the post-play hand. Show the original slots here.
        let playedID: Card.ID? = {
            guard step > 0, case .played = state.lastAction else { return nil }
            return round.steps[step - 1].handCardIDs.first { !state.handCardIDs.contains($0) }
        }()
        let hand = playedID == nil ? state : round.steps[step - 1]
        let ids = newestFirst ? Array(hand.handCardIDs.reversed()) : hand.handCardIDs
        let drawnID = playedID == nil ? nil : detail.ids.first
        return VStack(spacing: 3) {
            HStack(spacing: 12) {
                if newestFirst, let drawnID {
                    drawnCard(state.cards[drawnID])
                    Divider()
                }
                ForEach(ids, id: \.self) { id in
                    RevealingCard(card: hand.cards[id], showHistory: true)
                        .opacity(playedID == nil || playedID == id ? 1 : 0.62)
                        .overlay {
                            if playedID == id {
                                GameStyle.cardShape.strokeBorder(.tint, lineWidth: 3)
                                    .overlay(alignment: .top) {
                                        playBadge("Played", icon: "arrow.up", prominent: true)
                                    }
                            } else if detail.ids.contains(id) {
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
                if !newestFirst, let drawnID {
                    Divider()
                    drawnCard(state.cards[drawnID])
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
                    playing = false
                    moveStep(by: delta.width < 0 ? 1 : -1)
                }
            )
            Text(detail.summary)
                .contentTransition(.opacity)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, 14).padding(.vertical, 4)
                .background(Color(.Theme.background).opacity(0.8), in: Capsule())
            .popoverTip(HistoryNavigationTip(), arrowEdge: .bottom)
            strip(count: round.steps.count, selection: step, isRound: false) { index in
                round.detail(at: index, newestFirst: newestFirst).title
            } select: { playing = false; step = $0 }
            .id(round.number)
            strip(count: rounds.count, selection: selectedRound, isRound: true) {
                String(rounds[$0].number)
            } select: {
                playing = false
                step = 0
                selectedRound = $0
            }
        }
    }

    private func drawnCard(_ card: Card) -> some View {
        RevealingCard(card: card, showHistory: true)
            .overlay(alignment: .top) {
                playBadge("Drawn", icon: "arrow.down", prominent: false)
            }
    }

    private func playBadge(_ title: String, icon: String, prominent: Bool) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.bold())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(prominent ? Color(.Theme.buttonText) : Color(.Theme.primaryText))
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(prominent ? Color(.Theme.primaryButtonBackground) : Color(.Theme.background), in: Capsule())
            .offset(y: -9)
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
