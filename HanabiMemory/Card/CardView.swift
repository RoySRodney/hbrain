//
//  CardView.swift
//  HanabiMemory
//
//  Created by Rodney, Roy on 28.04.25.
//


import Foundation
import SwiftUI
import Combine

class CardViewVisibilityViewModel: ObservableObject {
    init() {
        TiltObserver.shared.tiltOpacity
            .receive(on: DispatchQueue.main)
            .map { opacity in
                switch SettingsModel.shared.tiltSetting {
                case .alwaysVisible:
                    1
                case .tiltHidesAll, .selectionButtonVisible:
                    opacity
                }
            }
            .assign(to: &$opacity)
    }

    @Published var opacity: CGFloat = 0
}

struct CardView: View {
//    @Environment(GameModel.self) var gameModel: GameModel
    @StateObject private var visibilityViewModel = CardViewVisibilityViewModel()
    var card: Card

    var body: some View {
        cardShape
            .overlay {
                ZStack {
                    VStack {
                        suitesOverlay
                        implicitsOverlay
                            .opacity(visibilityViewModel.opacity)
                        ranksOverlay
                    }
                    .padding(8)

                    activeBorder
                        .opacity(card.isActive ? 1 : 0)
                }
            }
    }

    @ViewBuilder private var cardShape: some View {
        RoundedRectangle(cornerRadius: 8)
            .aspectRatio(0.707, contentMode: .fit)
            .foregroundStyle(Color(.Theme.cardBackground))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color(.Theme.primaryButtonBackground).opacity(0.45))
            }
            .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
    }

    @ViewBuilder private var activeBorder: some View {
        RoundedRectangle(cornerRadius: 8)
            .strokeBorder(Color(.Theme.primaryButtonBackground), lineWidth: 4)
    }

    @ViewBuilder private var ranksOverlay: some View {
        ViewThatFits {
            rankTips(isMini: false)
            rankTips(isMini: true)
        }
        .fontWeight(.semibold)
        .frame(maxHeight: 20, alignment: .bottom)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: .bottomTrailing
        )
    }

    @ViewBuilder private func rankTips(isMini: Bool) -> some View {
        HStack(spacing: isMini ? 2 : 4) {
            ForEach(card.rankTips, id: \.self) { rankTip in
                if rankTip.isNegativeTip {
                    Image(systemName: "circle.slash")
                        .resizable()
                        .scaledToFit()
                        .opacity(0.5)
                        .background {
                            Text(rankTip.rank.description)
                                .font(isMini ? .footnote : nil)
                                .padding(.horizontal, isMini ? 1 : 5)
                        }
                        .padding(.horizontal, -1)
                } else {
                    VStack(spacing: 0) {
                        Text(rankTip.rank.description)
                            .font(.title)
                        if rankTip.touchedWhileChop {
                            Text("C")
                        }
                        if let givenInRound = rankTip.givenInRound {
                            Text("\(givenInRound)")
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var suitesOverlay: some View {
        ViewThatFits {
            HStack(alignment: .top, spacing: 0) {
                ForEach(card.suiteTips, id: \.self) {
                    defaultSuiteView($0)
                }
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(card.suiteTips, id: \.self) {
                    miniSuiteView($0)
                }
            }
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(card.suiteTips.enumerated().filter {
                        $0.0 % 2 == 0
                    }, id: \.1.self) {
                        miniSuiteView($0.1)
                    }
                }
                HStack(alignment: .top, spacing: 0) {
                    ForEach(card.suiteTips.enumerated().filter {
                        $0.0 % 2 == 1
                    }, id: \.1.self) {
                        miniSuiteView($0.1)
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

    @ViewBuilder private func defaultSuiteView(_ suiteTip: Card.SuiteHintViewModel) -> some View {
        suiteView(suiteTip, height: 30, backgroundPadding: 4, padding: 2)
    }

    @ViewBuilder private func miniSuiteView(_ suiteTip: Card.SuiteHintViewModel) -> some View {
        suiteView(suiteTip, height: 15, backgroundPadding: 2, padding: 2)
    }

    @ViewBuilder private func suiteView(
        _ suiteTip: Card.SuiteHintViewModel,
        height: CGFloat,
        backgroundPadding: CGFloat,
        padding: CGFloat
    ) -> some View {
        VStack(spacing: 0) {
            suiteTip.suite.icon
                .resizable()
                .scaledToFit()
                .frame(height: height)
                .fixedSize()
                .padding(backgroundPadding)
                .background(suiteTip.suite.color, in: Circle())
                .overlay { Circle().strokeBorder(Color(.Theme.primaryText).opacity(0.35)) }
                .padding(padding)
                .overlay {
                    if suiteTip.isNegativeTip {
                        Image(systemName: "circle.slash")
                            .resizable()
                            .scaledToFit()
                            .opacity(0.7)
                    }
                }
            if suiteTip.touchedWhileChop {
                Text("C")
            }
            if let givenInRound = suiteTip.givenInRound {
                Text("\(givenInRound)")
            }
        }
    }

    @ViewBuilder private var implicitsOverlay: some View {
        ForEach(card.implicitTips) { noteViewModel in
            ImplicitNoteView(
                ranks: noteViewModel.ranks,
                suites: noteViewModel.suites,
                condition: noteViewModel.condition
            )
            .overlay {
                Image(systemName: "xmark")
                    .resizable()
                    .opacity(noteViewModel.modifier == .negation ? 0.2 : 0)
            }
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}

// MARK: - Previews

#Preview(traits: .landscapeLeft) {
    @Previewable @State var gameModel = GameModel()

    HStack {
        CardView(
            card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.one))),
                    .init(round: 1, hint: .negativeHint(.suite(.blue))),
                    .init(round: 1, hint: .explicitHint(.suite(.green))),
                    .init(round: 1, hint: .negativeHint(.suite(.yellow))),
                ]
            )
        )
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .explicitHint(.rank(.four))),
                .init(round: 1, hint: .implicit(.red, .four, nil, .prompt)),
                .init(round: 1, hint: .implicit(.blue, .four, .negation, .finesse)),
                .init(round: 1, hint: .explicitHint(.suite(.blue))),
                .init(round: 1, hint: .explicitHint(.suite(.green))),
                .init(round: 1, hint: .explicitHint(.suite(.yellow))),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .explicitHint(.rank(.one))),
                .init(round: 1, hint: .negativeHint(.suite(.blue))),
                .init(round: 1, hint: .negativeHint(.suite(.green))),
                .init(round: 1, hint: .negativeHint(.suite(.yellow))),
                .init(round: 1, hint: .negativeHint(.suite(.white))),
            ]
        ))
        CardView(card: Card(
            id: 0,
            notes: [
                .init(round: 1, hint: .explicitHint(.rank(.one))),
                .init(round: 1, hint: .negativeHint(.suite(.blue))),
                .init(round: 1, hint: .negativeHint(.suite(.green))),
                .init(round: 1, hint: .negativeHint(.suite(.yellow)))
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
    .environment(gameModel)
}

#Preview(traits: .sizeThatFitsLayout) {
    @Previewable @State var gameModel = GameModel()

    VStack {
        HStack {
            CardView(
                card: Card(
                    id: 0,
                    notes: [
                        .init(round: 1, hint: .explicitHint(.rank(.one))),
                        .init(round: 1, hint: .negativeHint(.suite(.blue))),
                        .init(round: 1, hint: .explicitHint(.suite(.green))),
                        .init(round: 1, hint: .negativeHint(.suite(.yellow))),
                    ]
                )
            )
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.four))),
                    .init(round: 1, hint: .implicit(.red, .four, .negation, .prompt)),
                    .init(round: 1, hint: .implicit(.blue, .four, nil, nil)),
                    .init(round: 1, hint: .explicitHint(.suite(.blue))),
                    .init(round: 1, hint: .explicitHint(.suite(.green))),
                    .init(round: 1, hint: .explicitHint(.suite(.yellow))),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.one))),
                    .init(round: 1, hint: .negativeHint(.suite(.blue))),
                    .init(round: 1, hint: .negativeHint(.suite(.green))),
                    .init(round: 1, hint: .negativeHint(.suite(.yellow))),
                    .init(round: 1, hint: .negativeHint(.suite(.white))),
                ]
            ))
            CardView(card: Card(
                id: 0,
                notes: [
                    .init(round: 1, hint: .explicitHint(.rank(.one))),
                    .init(round: 1, hint: .negativeHint(.suite(.blue))),
                    .init(round: 1, hint: .negativeHint(.suite(.green))),
                    .init(round: 1, hint: .negativeHint(.suite(.yellow)))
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
    .environment(gameModel)
}
