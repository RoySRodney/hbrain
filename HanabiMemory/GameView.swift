import SwiftUI
import TipKit

struct CardFrames: PreferenceKey {
    static let defaultValue: [Card.ID: CGRect] = [:]

    static func reduce(value: inout [Card.ID: CGRect], nextValue: () -> [Card.ID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct HintDrag {
    let selection: HintSelection
    let location: CGPoint
    enum Destination: Equatable {
        case card(Card.ID)
        case noCards
    }

    let destination: Destination?

    var target: Card.ID? {
        if case .card(let id) = destination { return id }
        return nil
    }
}

struct GameView: View {
    let gameModel: GameModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drop: HintDrop?
    @State private var dropCount = 0
    @State private var cardFrames: [Card.ID: CGRect] = [:]
    @State private var noCardsFrame: CGRect = .zero
    @State private var drag: HintDrag?
    @Namespace private var cardNamespace
    @State private var expanded = false
    @State private var previewingUndo = false
    // The toolbar is recreated after each interaction. Only prompt on initial launch.
    @State private var showingNewGameMenu = true
    @State private var interaction: GameInteraction = .idle
    @State private var hintTips = TipGroup {
        MarkCardsTip()
        NegativeHintsTip()
    }
    @State private var tips = TipGroup {
        IntroTip()
        ReceiveHintTip()
        QuickHintTip()
        PlayACardTip()
        GiveHintTip()
        ExpandHandTip()
        ChopTip()
    }

    private var isEditing: Bool {
        if case .editing = interaction { return true }
        return false
    }

    private var hand: some View {
        GameHandView(interaction: $interaction, gameViewNamespace: cardNamespace,
                     tips: tips, drag: drag, cardFrames: cardFrames, expanded: expanded,
                     undoPreview: previewingUndo ? gameModel.gameHistory.dropLast().last : nil)
            .allowsHitTesting(!expanded && !previewingUndo)
            .onPreferenceChange(CardFrames.self) { cardFrames = $0 }
    }

    var body: some View {
        hand
            .padding(.horizontal)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: expanded ? .center : .bottom)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !expanded {
                    bottomBar
                        .opacity(isEditing ? 0 : 1)
                        .transition(.opacity)
                }
            }
            .opacity(gameModel.handCardIDs.isEmpty ? 0 : 1)
            .safeAreaInset(edge: .top, spacing: 0) {
                if !expanded {
                    topBar
                        .opacity(drag == nil && !isEditing ? 1 : 0)
                        .overlay {
                            if let drag {
                                HStack(spacing: 10) {
                                    HintSymbol(hint: drag.selection.hint)
                                        .background(.background, in: Circle())
                                        .accessibilityLabel(drag.selection.hint.description)
                                    Divider().frame(height: 16)
                                    if drag.destination == .noCards {
                                        Text("Release to hint no cards")
                                    } else if let target = drag.target {
                                        let count = drag.selection.quickHintCards(for: target).count
                                        Text(count == 1 ? "Release to hint" : "Release to hint \(count) cards")
                                    } else {
                                        if drag.selection.allowed.isEmpty {
                                            Text("Drop on “No cards”")
                                        } else if drag.selection.required.isEmpty {
                                            Text("Drop on a card or “No cards”")
                                        } else {
                                            Text("Drop on a card")
                                        }
                                    }
                                }
                                .font(.subheadline)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(.regularMaterial, in: Capsule())
                                .allowsHitTesting(false)
                            }
                        }
                        .animation(.easeOut(duration: 0.15), value: drag != nil)
                        .transition(.opacity)
                }
            }
            // Keep both toolbar insets on the hand while the editor uses the full screen.
            .allowsHitTesting(!isEditing)
            .accessibilityHidden(isEditing)
            .overlay {
                if case .editing(let card, let editId) = interaction {
                    FocusedCardView(
                        gameViewNamespace: cardNamespace,
                        onDismiss: { edited in
                            guard case .editing(let current, _) = interaction, current.id == edited.id else { return }
                            withAnimation(GameStyle.transition) {
                                gameModel.updateCard(card: edited)
                                interaction = .idle
                            }
                        },
                        focusCard: card
                    )
                    // A new card needs its own draft even while the previous editor is animating out.
                    .id(editId)
                    .padding([.horizontal, .top])
                }
            }
            .overlay {
                if let drag {
                    GeometryReader { proxy in
                        let location = drag.location
                        let frame = proxy.frame(in: .global)
                        let y = location.y - frame.minY
                        HintPointer(drag: drag, showBadge: y > HintPointer.badgeThreshold)
                            .position(x: location.x - frame.minX, y: y)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .overlay {
                if let drop, !reduceMotion {
                    GeometryReader { proxy in
                        let frame = proxy.frame(in: .global)
                        let startY = drop.start.y - frame.minY
                        let badgeOffset = startY > HintPointer.badgeThreshold ? HintPointer.badgeOffset : 0
                        HintSymbol(hint: drop.hint)
                            .padding(7)
                            .background(.regularMaterial, in: Circle())
                            .scaleEffect(drop.arrived ? 0.25 : 1.12)
                            .opacity(drop.arrived ? 0 : 1)
                            .position(
                                x: (drop.arrived ? drop.end.x : drop.start.x) - frame.minX,
                                y: drop.arrived ? drop.end.y - frame.minY : startY - badgeOffset
                            )
                            .onAppear {
                                withAnimation(.easeIn(duration: 0.22)) {
                                    self.drop?.arrived = true
                                } completion: {
                                    if self.drop?.id == drop.id { self.drop = nil }
                                }
                            }
                    }
                    .id(drop.id)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: dropCount)
            .sensoryFeedback(.impact(weight: .light), trigger: drag != nil) { _, active in active }
            .sensoryFeedback(.selection, trigger: drag?.destination) { _, target in target != nil }
            .background {
                Image(.Theme.festivalSky)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .onTapGesture {
                        guard interaction.departingCardID == nil else { return }
                        withAnimation(GameStyle.transition) { interaction = .idle }
                    }
            }
            .foregroundStyle(Color(.Theme.primaryText))
            .tint(Color(.Theme.primaryButtonBackground))
            .animation(.default, value: interaction.selection?.hint)
            .environment(gameModel)
            .overlay {
                if expanded {
                    Button { expanded = false } label: {
                        Color.clear.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .ignoresSafeArea()
                    .accessibilityLabel("Show controls")
                    .accessibilityAction(.escape) { expanded = false }
                } else {
                    TipView(tips.currentTip as? IntroTip)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.25), value: expanded)
    }

    private func noCardsTarget(active: Bool) -> some View {
        Label("No cards", systemImage: "circle.slash")
            .font(.subheadline.bold())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(active ? Color(.Theme.buttonText) : Color(.Theme.primaryText))
            .background(active ? Color(.Theme.primaryButtonBackground) : Color(.Theme.background), in: Capsule())
            .overlay {
                Capsule().strokeBorder(.tint, style: StrokeStyle(lineWidth: 2, dash: active ? [] : [5, 4]))
            }
            .allowsHitTesting(false)
    }

    private var topBar: some View {
        HStack {
            if interaction.selection == nil {
                GameToolbar(gameModel: gameModel,
                            giveHintTip: interaction.isIdle && drag == nil ? tips.currentTip as? GiveHintTip : nil,
                            isPresentingUndoConfirmation: $previewingUndo,
                            isPresentingNewGameMenu: $showingNewGameMenu)
                if !gameModel.handCardIDs.isEmpty {
                    Button("Expand hand", systemImage: "arrow.up.left.and.arrow.down.right") {
                        guard interaction.isIdle, drag == nil else { return }
                        expanded = true
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .disabled(drag != nil)
                    .popoverTip(interaction.isIdle && drag == nil ? tips.currentTip as? ExpandHandTip : nil)
                }
            } else {
                if let selection = interaction.selection {
                    @Bindable var draft = selection
                    Toggle("Mark touched cards", isOn: $draft.marksCards)
                        .fixedSize()
                        .popoverTip(hintTips.currentTip as? MarkCardsTip, arrowEdge: .top)
                    Divider().frame(height: 22)
                    Toggle("Mark non-matches", isOn: $draft.addNegativeHints)
                        .fixedSize()
                        .accessibilityHint("Record that unselected cards do not match this hint.")
                        .popoverTip(hintTips.currentTip as? NegativeHintsTip, arrowEdge: .top)
                }
                Spacer()
            }
        }
        .gameToolbarStyle()
        .disabled(interaction.isPlaying)
    }

    private var bottomBar: some View {
        BottomActionBarView(interaction: $interaction, tips: tips,
                            cardFrames: cardFrames, noCardsFrame: noCardsFrame, drag: $drag) { hint, point, frame in
            dropCount += 1
            guard !reduceMotion else { return }
            drop = HintDrop(hint: hint, start: point, end: CGPoint(x: frame.midX, y: frame.midY))
        }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { noCardsFrame = $0 }
        .overlay {
            if let drag, drag.selection.required.isEmpty {
                noCardsTarget(active: drag.destination == .noCards)
                    .padding(.vertical, 6)
            }
        }
        .disabled(interaction.departingCardID != nil)
    }
}

private struct HintDrop: Identifiable {
    let id = UUID()
    let hint: Note.ExplicitHint
    let start: CGPoint
    let end: CGPoint
    var arrived = false
}

private struct HintPointer: View {
    static let badgeThreshold: CGFloat = 115
    static let badgeOffset: CGFloat = 58

    let drag: HintDrag
    let showBadge: Bool

    var body: some View {
        let ready = drag.destination != nil
        ZStack {
            Circle()
                .stroke(.black.opacity(0.45), lineWidth: 6)
            Circle()
                .stroke(.white, style: StrokeStyle(lineWidth: 3, dash: ready ? [] : [6, 4]))
            Circle()
                .fill(.white)
                .frame(width: 6, height: 6)

            if showBadge {
                Capsule()
                    .fill(.white)
                    .frame(width: 3, height: 14)
                    .offset(y: -31)
                HintSymbol(hint: drag.selection.hint)
                    .padding(7)
                    .background(.regularMaterial, in: Circle())
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                    .scaleEffect(ready ? 1.12 : 1)
                    .offset(y: -Self.badgeOffset)
            }
        }
        .frame(width: 50, height: 50)
        .shadow(color: .black.opacity(0.35), radius: 3, y: 2)
        .animation(.snappy(duration: 0.15), value: ready)
    }
}
