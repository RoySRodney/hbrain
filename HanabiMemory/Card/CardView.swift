//
//  CardView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import SwiftUI

struct RevealingCard: View {
    @Environment(SettingsModel.self) private var settings
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let card: Card
    var confirmedCard: Card? = nil
    var showHistory = false

    var body: some View {
        let identity = settings.revealKnownCards
            ? CardKnowledge(notes: card.notes).identity(using: settings.gameRules)
            : nil
        let confirmedHints = confirmedCard.map {
            CardHints(card: $0, showChop: settings.chopSetting.isEnabled,
                      showHistory: showHistory, rules: settings.gameRules)
        }
        let previewFace = identity != nil && confirmedCard.map {
            CardKnowledge(notes: $0.notes).identity(using: settings.gameRules) != identity
        } == true
        CardFlip(card: card, identity: identity, showHistory: showHistory,
                 confirmedHints: confirmedHints, previewFace: previewFace,
                 previewTouch: card.isActive && confirmedCard?.isActive == false,
                 progress: identity == nil ? 0 : 1)
            .animation(reduceMotion || identity == nil ? nil : .easeInOut(duration: 0.38), value: identity != nil)
            .accessibilityValue(identity.map { "\($0.suit) \($0.rank.description)" } ?? "")
    }
}

private struct CardFlip: View, Animatable {
    let card: Card
    let identity: CardKnowledge.Identity?
    let showHistory: Bool
    let confirmedHints: CardHints?
    let previewFace: Bool
    let previewTouch: Bool
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        // Swap faces edge-on and rotate the front toward the viewer without mirroring it.
        let faceUp = progress >= 0.5
        let angle = (faceUp ? progress - 1 : progress) * 180
        CardView(card: card, identity: faceUp ? identity : nil, showHistory: showHistory,
                 confirmedHints: confirmedHints, previewFace: previewFace, previewTouch: previewTouch)
            .compositingGroup()
            .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
    }
}

private extension View {
    func forecast(_ pending: Bool, radius: CGFloat = 6, outset: CGFloat = 0) -> some View {
        self.opacity(pending ? 0.6 : 1)
            .overlay {
                if pending {
                    RoundedRectangle(cornerRadius: radius)
                        .strokeBorder(Color(.Theme.primaryText), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                        .padding(-outset)
                        .allowsHitTesting(false)
                }
            }
    }
}

struct CardView: View {
    @Environment(SettingsModel.self) private var settings
    let card: Card
    var identity: CardKnowledge.Identity? = nil
    var showHistory = false

    var confirmedHints: CardHints? = nil
    var previewFace = false
    var previewTouch = false

    var body: some View {
        cardShape
            .overlay {
                if let identity {
                    IdentifiedCardFace(identity: identity)
                        .clipShape(GameStyle.cardShape)
                        .forecast(previewFace, radius: 8)
                        .padding(previewFace ? 4 : 0)
                } else {
                    let hints = CardHints(
                        card: card, showChop: settings.chopSetting.isEnabled,
                        showHistory: showHistory, rules: settings.gameRules
                    )
                    VStack {
                        suitsOverlay(hints.suits)
                        implicitsOverlay(hints.implicit)
                            .modifier(TiltVisibility(.notes))
                        ranksOverlay(hints.ranks)
                    }
                    .padding(8)

                }
            }
            .overlay { activeBorder.opacity(card.isActive ? 1 : 0) }
    }

    @ViewBuilder private var cardShape: some View {
        GameStyle.cardShape
            .aspectRatio(GameStyle.cardAspectRatio, contentMode: .fit)
            .foregroundStyle(Color(.Theme.cardBackground))
            .overlay {
                GameStyle.cardShape
                    .strokeBorder(Color(.Theme.primaryButtonBackground).opacity(0.45))
            }
            .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
    }

    @ViewBuilder private var activeBorder: some View {
        GameStyle.cardShape
            .strokeBorder(Color(.Theme.primaryButtonBackground),
                          style: StrokeStyle(lineWidth: identity == nil ? 4 : 2,
                                             dash: previewTouch ? [7, 5] : []))
    }

    @ViewBuilder private func ranksOverlay(_ hints: [Card.RankHintViewModel]) -> some View {
        ViewThatFits {
            rankHints(hints, isMini: false)
            rankHints(hints, isMini: true)
        }
        .fontWeight(.semibold)
        .frame(maxHeight: 20, alignment: .bottom)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .bottomTrailing
        )
    }

    @ViewBuilder private func rankHints(_ hints: [Card.RankHintViewModel], isMini: Bool) -> some View {
        HStack(spacing: isMini ? 2 : 4) {
            ForEach(hints, id: \.self) { rankHint in
                Group {
                    if rankHint.isNegativeHint {
                        Image(systemName: "circle.slash")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.5)
                            .background {
                                Text(rankHint.rank.description)
                                    .font(isMini ? .footnote : nil)
                                    .padding(.horizontal, isMini ? 1 : 5)
                            }
                            .padding(.horizontal, -1)
                    } else {
                        VStack(spacing: 0) {
                            Text(rankHint.rank.description)
                                .font(.title)
                                .overlay(alignment: .top) {
                                    if rankHint.touchedWhileChop {
                                        chopMarker.alignmentGuide(.top) { $0[.bottom] }
                                    }
                                }
                            if let givenInRound = rankHint.givenInRound {
                                Text("\(givenInRound)")
                            }
                        }
                    }
                }
                .forecast(confirmedHints?.ranks.contains(rankHint) == false, outset: rankHint.isNegativeHint ? 1 : 3)
            }
        }
    }

    @ViewBuilder private func suitsOverlay(_ hints: [Card.SuitHintViewModel]) -> some View {
        ViewThatFits {
            HStack(alignment: .top, spacing: 0) {
                ForEach(hints, id: \.self) {
                    defaultSuitView($0)
                }
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(hints, id: \.self) {
                    miniSuitView($0)
                }
            }
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(hints.enumerated().filter {
                        $0.0 % 2 == 0
                    }, id: \.1.self) {
                        miniSuitView($0.1)
                    }
                }
                HStack(alignment: .top, spacing: 0) {
                    ForEach(hints.enumerated().filter {
                        $0.0 % 2 == 1
                    }, id: \.1.self) {
                        miniSuitView($0.1)
                    }
                }
            }
        }
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .topLeading
        )
    }

    @ViewBuilder private func defaultSuitView(_ suitHint: Card.SuitHintViewModel) -> some View {
        suitView(suitHint, height: 30, backgroundPadding: 4, padding: 2)
    }

    @ViewBuilder private func miniSuitView(_ suitHint: Card.SuitHintViewModel) -> some View {
        suitView(suitHint, height: 15, backgroundPadding: 2, padding: 2)
    }

    @ViewBuilder private func suitView(
        _ suitHint: Card.SuitHintViewModel,
        height: CGFloat,
        backgroundPadding: CGFloat,
        padding: CGFloat
    ) -> some View {
        VStack(spacing: 0) {
            SuitIcon(suit: suitHint.suit)
                .frame(height: height)
                .fixedSize()
                .padding(backgroundPadding)
                .background(suitHint.suit.color, in: Circle())
                .overlay { Circle().strokeBorder(Color(.Theme.primaryText).opacity(0.35)) }
                .padding(padding)
                .overlay {
                    if suitHint.isNegativeHint {
                        Image(systemName: "circle.slash")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.7)
                    }
                }
                .overlay(alignment: .bottom) {
                    if suitHint.touchedWhileChop {
                        chopMarker.alignmentGuide(.bottom) { $0[.top] }
                    }
                }
            if let givenInRound = suitHint.givenInRound {
                Text("\(givenInRound)")
                    .padding(.top, settings.chopSetting.isEnabled ? 16 : 0)
            }
        }
        .forecast(confirmedHints?.suits.contains(suitHint) == false)
    }

    private var chopMarker: some View {
        Text("C")
            .font(.caption.bold())
            .fixedSize()
            .modifier(TiltVisibility(.chop))
    }

    @ViewBuilder private func implicitsOverlay(_ hints: [Card.ImplicitHintViewModel]) -> some View {
        ForEach(hints) { noteViewModel in
            ImplicitNoteView(
                ranks: noteViewModel.ranks,
                suits: noteViewModel.suits,
                condition: noteViewModel.condition
            )
            .overlay {
                Image(systemName: "xmark")
                    .resizable()
                    .opacity(noteViewModel.modifier == .negation ? 0.2 : 0)
            }
            .clipShape(GameStyle.cardShape)
            .forecast(confirmedHints?.implicit.contains(noteViewModel) == false)
        }
    }
}

// MARK: - Previews

#Preview(traits: .landscapeLeft) {

    HStack {
        CardView(
            card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.one))),
                    .init(round: 1, hint: .negativeHint(.suit(.blue))),
                    .init(round: 1, hint: .explicitHint(.suit(.green))),
                    .init(round: 1, hint: .negativeHint(.suit(.yellow))),
                ]
            )
        )
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .explicitHint(.rank(.four))),
                .init(round: 1, hint: .implicit(.red, .four, nil, .prompt)),
                .init(round: 1, hint: .implicit(.blue, .four, .negation, .finesse)),
                .init(round: 1, hint: .explicitHint(.suit(.blue))),
                .init(round: 1, hint: .explicitHint(.suit(.green))),
                .init(round: 1, hint: .explicitHint(.suit(.yellow))),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .explicitHint(.rank(.one))),
                .init(round: 1, hint: .negativeHint(.suit(.blue))),
                .init(round: 1, hint: .negativeHint(.suit(.green))),
                .init(round: 1, hint: .negativeHint(.suit(.yellow))),
                .init(round: 1, hint: .negativeHint(.suit(.white))),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .explicitHint(.rank(.one))),
                .init(round: 1, hint: .negativeHint(.suit(.blue))),
                .init(round: 1, hint: .negativeHint(.suit(.green))),
                .init(round: 1, hint: .negativeHint(.suit(.yellow)))
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .negativeHint(.rank(.four))),
                .init(round: 1, hint: .negativeHint(.rank(.one)))
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .negativeHint(.rank(.four))),
                .init(round: 1, hint: .negativeHint(.rank(.one))),
                .init(round: 1, hint: .negativeHint(.rank(.three))),
                .init(round: 1, hint: .negativeHint(.rank(.two)))
            ]
        ))
    }
    .environment(SettingsModel(defaults: nil))
    .environment(TiltObserver())
}

#Preview(traits: .sizeThatFitsLayout) {

    VStack {
        HStack {
            CardView(
                card: Card(
                    id: 0,
                    notes: [
                        .init(round: 1, hint: .explicitHint(.rank(.one))),
                        .init(round: 1, hint: .negativeHint(.suit(.blue))),
                        .init(round: 1, hint: .explicitHint(.suit(.green))),
                        .init(round: 1, hint: .negativeHint(.suit(.yellow))),
                    ]
                )
            )
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.four))),
                    .init(round: 1, hint: .implicit(.red, .four, .negation, .prompt)),
                    .init(round: 1, hint: .implicit(.blue, .four, nil, nil)),
                    .init(round: 1, hint: .explicitHint(.suit(.blue))),
                    .init(round: 1, hint: .explicitHint(.suit(.green))),
                    .init(round: 1, hint: .explicitHint(.suit(.yellow))),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.one))),
                    .init(round: 1, hint: .negativeHint(.suit(.blue))),
                    .init(round: 1, hint: .negativeHint(.suit(.green))),
                    .init(round: 1, hint: .negativeHint(.suit(.yellow))),
                    .init(round: 1, hint: .negativeHint(.suit(.white))),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.one))),
                    .init(round: 1, hint: .negativeHint(.suit(.blue))),
                    .init(round: 1, hint: .negativeHint(.suit(.green))),
                    .init(round: 1, hint: .negativeHint(.suit(.yellow)))
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .negativeHint(.rank(.four))),
                    .init(round: 1, hint: .negativeHint(.rank(.one)))
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .negativeHint(.rank(.four))),
                    .init(round: 1, hint: .negativeHint(.rank(.one))),
                    .init(round: 1, hint: .negativeHint(.rank(.three))),
                    .init(round: 1, hint: .negativeHint(.rank(.two)))
                ]
            ))
        }
    }
    .padding()
    .environment(SettingsModel(defaults: nil))
    .environment(TiltObserver())
}
